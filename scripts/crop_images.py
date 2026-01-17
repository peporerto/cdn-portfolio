import os
from PIL import Image

# Directory containing screenshots
IMG_DIR = 'docs/screenshots'
# Pixels to crop from the top (Standard browser bar approx 100-120px)
CROP_HEIGHT = 120

extensions = ('.png', '.jpg', '.jpeg')

print(f"Starting crop process in {IMG_DIR}...")

for filename in os.listdir(IMG_DIR):
    if filename.lower().endswith(extensions):
        filepath = os.path.join(IMG_DIR, filename)
        try:
            with Image.open(filepath) as img:
                width, height = img.size
                
                # Check if image is large enough
                if height <= CROP_HEIGHT:
                    print(f"Skipping {filename}: Image too small ({height}px)")
                    continue
                
                # Define crop box (left, upper, right, lower)
                # We start 'upper' at CROP_HEIGHT to cut off the top
                box = (0, CROP_HEIGHT, width, height)
                
                cropped_img = img.crop(box)
                
                # Overwrite the original file
                cropped_img.save(filepath)
                print(f"✅ Cropped {filename} (Removed top {CROP_HEIGHT}px)")
                
        except Exception as e:
            print(f"❌ Error processing {filename}: {e}")

print("Done.")
