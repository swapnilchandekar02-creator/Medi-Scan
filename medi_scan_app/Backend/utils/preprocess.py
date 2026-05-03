import cv2
import numpy as np

from tensorflow.keras.applications.efficientnet import preprocess_input as eff_preprocess
from tensorflow.keras.applications.densenet import preprocess_input as dense_preprocess


# Image size used for ALL models
IMG_SIZE = 380


def preprocess_eff(img):
    """
    Preprocess image for EfficientNet models
    (EfficientNetB0 and EfficientNetB4)
    """

    # Convert grayscale → RGB
    if len(img.shape) == 2:
        img = cv2.cvtColor(img, cv2.COLOR_GRAY2RGB)
    else:
        img = cv2.cvtColor(img, cv2.COLOR_BGR2RGB)

    # Resize
    img = cv2.resize(img, (IMG_SIZE, IMG_SIZE))

    # Convert to float32
    img = img.astype("float32")

    # Add batch dimension
    img = np.expand_dims(img, axis=0)

    # EfficientNet preprocessing
    img = eff_preprocess(img)

    return img


def preprocess_dense(img):
    """
    Preprocess image for DenseNet169
    """

    # Convert grayscale → RGB
    if len(img.shape) == 2:
        img = cv2.cvtColor(img, cv2.COLOR_GRAY2RGB)
    else:
        img = cv2.cvtColor(img, cv2.COLOR_BGR2RGB)

    # Resize
    img = cv2.resize(img, (IMG_SIZE, IMG_SIZE))

    # Convert to float32
    img = img.astype("float32")

    # Add batch dimension
    img = np.expand_dims(img, axis=0)

    # DenseNet preprocessing
    img = dense_preprocess(img)

    return img