
import re

file_path = r'e:\difwa_vendor\difwa-continue-vendor-app\lib\src\features\dashboard\presentation\views\dashboard_view.dart'

with open(file_path, 'r') as f:
    content = f.read()

for match in re.finditer(r'\.w', content):
    start = match.start()
    # Get the line number
    line_no = content.count('\n', 0, start) + 1
    # Get the whole line
    line_start = content.rfind('\n', 0, start) + 1
    line_end = content.find('\n', start)
    line_text = content[line_start:line_end]
    print(f"Line {line_no}: {line_text.strip()}")
