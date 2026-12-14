import os
import glob
import re

ui_files = glob.glob('scripts/ui/**/*.gd', recursive=True)

modified_files = 0
for fpath in ui_files:
    with open(fpath, 'r', encoding='utf-8') as f:
        lines = f.readlines()
        
    new_lines = []
    i = 0
    modified = False
    while i < len(lines):
        line = lines[i]
        new_lines.append(line)
        
        match = re.match(r'^(\s*)func _on_[a-z_0-9]+_pressed.*:\s*$', line)
        if match:
            # check if next line already has SFX
            if i + 1 < len(lines) and 'SFX.play' not in lines[i+1]:
                indent = match.group(1) + '\t'
                new_lines.append(indent + 'if SFX: SFX.play("menu_select", -5.0)\n')
                modified = True
        i += 1
        
    if modified:
        with open(fpath, 'w', encoding='utf-8') as f:
            f.writelines(new_lines)
        print(f"Updated {fpath}")
        modified_files += 1

print(f"Done. Modified {modified_files} files.")
