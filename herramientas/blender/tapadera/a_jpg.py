# La hoja comparada en JPG (en PNG pesa 14 MB). Uso: python a_jpg.py hoja.png hoja.jpg
import sys
from PIL import Image

Image.open(sys.argv[1]).convert("RGB").save(sys.argv[2], quality=88, optimize=True)