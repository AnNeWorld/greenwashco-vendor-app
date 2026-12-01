from PIL import Image

def process_icon(input_path, output_path):
    img = Image.open(input_path).convert("RGBA")
    datas = img.getdata()

    newData = []
    for item in datas:
        # Check if the pixel is white or very close to white
        if item[0] > 230 and item[1] > 230 and item[2] > 230:
            # Change all white (also shades of whites) to transparent
            newData.append((255, 255, 255, 0))
        else:
            # Change all other colors to solid white
            newData.append((255, 255, 255, 255))

    img.putdata(newData)
    img.save(output_path, "PNG")

process_icon('assets/images/app_logo.png', 'android/app/src/main/res/drawable/app_icon.png')
print("Icon processed successfully!")
