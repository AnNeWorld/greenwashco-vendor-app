
import re

file_path = r'e:\difwa_vendor\difwa-continue-vendor-app\lib\src\features\dashboard\presentation\views\dashboard_view.dart'

with open(file_path, 'r') as f:
    content = f.read()

# Search for .w followed by something that is not part of a recognized word
for match in re.finditer(r'\.w(\w*)', content):
    word = match.group(1)
    if word not in ['hite', 'idth', 'ithOpacity', '900', '500', 'atch', 'ifi_off_rounded', 'hite70']:
        start = match.start()
        line_no = content.count('\n', 0, start) + 1
        print(f"Line {line_no}: Found '.w{word}'")
