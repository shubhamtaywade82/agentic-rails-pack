import json, hashlib, re, os, sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', '..'))
FILES = [
    ('RSPEC', 'docs/testing/RSPEC.md'),
    ('MINITEST', 'docs/testing/MINITEST.md'),
    ('README', 'docs/testing/README.md'),
]

out = []
for doc, rel in FILES:
    path = os.path.join(ROOT, rel)
    with open(path) as f:
        lines = f.readlines()
    i = 0
    n = len(lines)
    fence_id = 0
    while i < n:
        m = re.match(r'^```([^\n]*)\n', lines[i])
        if m:
            lang = m.group(1).strip()
            start = i + 1  # 1-based line of opening fence
            i += 1
            body = []
            while i < n and not lines[i].startswith('```'):
                body.append(lines[i])
                i += 1
            # closing fence at i
            end = i + 1  # 1-based line of closing fence
            content = ''.join(body)
            sha = hashlib.sha256(content.encode()).hexdigest()
            fence_id += 1
            out.append({
                'id': f'{doc}-{fence_id:04d}',
                'document': doc,
                'file': rel,
                'language': lang if lang else '(none)',
                'start_line': start,
                'end_line': end,
                'line_count': len(body),
                'sha256': sha,
                'content': content,
            })
            i += 1  # skip closing fence
        else:
            i += 1

# write manifest
manifest_path = os.path.join(os.path.dirname(__file__), '..', 'manifests', 'fence-inventory.json')
os.makedirs(os.path.dirname(manifest_path), exist_ok=True)
with open(manifest_path, 'w') as f:
    json.dump({'version': '2.78.0', 'total': len(out), 'fences': out}, f, indent=2)
print(f'Extracted {len(out)} fences -> {manifest_path}')
