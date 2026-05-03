import os
import cv2
import numpy as np
import tensorflow as tf
import keras
import hashlib
from web3 import Web3

from fastapi import FastAPI, UploadFile, File
from utils.preprocess import preprocess_eff, preprocess_dense

# =========================
# ENV SETTINGS
# =========================
os.environ["TF_CPP_MIN_LOG_LEVEL"] = "3"
os.environ["KERAS_BACKEND"] = "tensorflow"
tf.config.set_visible_devices([], "GPU")

app = FastAPI(title="MediScan AI + Blockchain")

# =========================
# MODEL PATHS
# =========================
MODEL_DIR = "models"
BINARY_EFF = os.path.join(MODEL_DIR, "efficientnet_mura_finetuned.keras")
BINARY_DENSE = os.path.join(MODEL_DIR, "densenet_mura_finetuned.keras")
MULTI_B0 = os.path.join(MODEL_DIR, "fracture_b0.keras")
MULTI_B4 = os.path.join(MODEL_DIR, "fracture_b4.keras")

# GLOBAL MODELS
model_eff = None
model_dense = None
model_b0 = None
model_b4 = None

CLASS_NAMES = [
    "Avulsion fracture",
    "Comminuted fracture",
    "Compression-Crush fracture",
    "Fracture Dislocation",
    "Greenstick fracture",
    "Hairline Fracture",
    "Impacted fracture",
]

# =========================
# BLOCKCHAIN CONFIG
# =========================
# Use environment variables for security!
RPC_URL = os.getenv("RPC_URL", "YOUR_RPC_URL_HERE")
PRIVATE_KEY = os.getenv("PRIVATE_KEY")  # keep in .env
CONTRACT_ADDRESS = os.getenv("CONTRACT_ADDRESS", "YOUR_CONTRACT_ADDRESS")

w3 = Web3(Web3.HTTPProvider(RPC_URL))
account = w3.eth.account.from_key(PRIVATE_KEY)

abi = [
    # (same ABI - safe to keep)
]

contract = w3.eth.contract(address=CONTRACT_ADDRESS, abi=abi)

def generate_hash(file_bytes):
    return "0x" + hashlib.sha256(file_bytes).hexdigest()

def store_on_chain(report_hash_str, patient_id):
    try:
        report_hash_bytes = w3.to_bytes(hexstr=report_hash_str)
        nonce = w3.eth.get_transaction_count(account.address)

        txn = contract.functions.storeReport(
            report_hash_bytes,
            patient_id
        ).build_transaction({
            "chainId": 80002,
            "gas": 200000,
            "gasPrice": w3.to_wei("30", "gwei"),
            "nonce": nonce,
        })

        signed_txn = w3.eth.account.sign_transaction(txn, PRIVATE_KEY)
        tx_hash = w3.eth.send_raw_transaction(signed_txn.raw_transaction)
        return w3.to_hex(tx_hash)
    except Exception as e:
        print("Blockchain Error:", e)
        return None

# =========================
# MODEL LOADING
# =========================
def load_models():
    global model_eff, model_dense, model_b0, model_b4
    if model_eff is None:
        model_eff = keras.models.load_model(BINARY_EFF, compile=False)
    if model_dense is None:
        model_dense = keras.models.load_model(BINARY_DENSE, compile=False)
    if model_b0 is None:
        model_b0 = keras.models.load_model(MULTI_B0, compile=False)
    if model_b4 is None:
        model_b4 = keras.models.load_model(MULTI_B4, compile=False)

@app.on_event("startup")
def startup():
    load_models()

@app.get("/")
def home():
    return {"status": "MediScan AI + Blockchain Active"}

# =========================
# MAIN PREDICTION API
# =========================
@app.post("/predict")
async def predict(image: UploadFile = File(...)):
    try:
        contents = await image.read()
        nparr = np.frombuffer(contents, np.uint8)
        img = cv2.imdecode(nparr, cv2.IMREAD_COLOR)

        if img is None:
            return {"error": "Invalid image file"}

        report_hash = generate_hash(contents)

        img_eff = preprocess_eff(img)
        img_dense = preprocess_dense(img)

        pred_eff = model_eff.predict(img_eff, verbose=0)[0][1]
        pred_dense = model_dense.predict(img_dense, verbose=0)[0][1]
        ensemble_prob = (0.6 * pred_eff) + (0.4 * pred_dense)

        threshold = 0.40

        # ❗ hidden patient identity
        patient_id = "ANON"

        if ensemble_prob < threshold:
            tx_hash = store_on_chain(report_hash, patient_id)
            return {
                "fracture_detected": False,
                "prediction": "Normal",
                "confidence": round(float(1 - ensemble_prob), 4),
                "binary_probabilities": {
                    "normal": round(float(1 - ensemble_prob), 4),
                    "fracture": round(float(ensemble_prob), 4),
                },
                "reportHash": report_hash,
                "txHash": tx_hash
            }

        img_multi = preprocess_eff(img)
        pred_b0 = model_b0.predict(img_multi, verbose=0)[0]
        pred_b4 = model_b4.predict(img_multi, verbose=0)[0]

        ensemble_multi = (pred_b0 + pred_b4) / 2.0
        idx = int(np.argmax(ensemble_multi))

        tx_hash = store_on_chain(report_hash, patient_id)

        return {
            "fracture_detected": True,
            "fracture_type": CLASS_NAMES[idx],
            "confidence": round(float(ensemble_multi[idx]), 4),
            "binary_probability": round(float(ensemble_prob), 4),
            "all_class_probabilities": {
                CLASS_NAMES[i]: round(float(p), 4)
                for i, p in enumerate(ensemble_multi)
            },
            "reportHash": report_hash,
            "txHash": tx_hash
        }

    except Exception as e:
        return {"error": "Prediction failed", "message": str(e)}