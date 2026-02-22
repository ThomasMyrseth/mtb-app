import re

def get_tables(filename):
    tables = {}
    with open(filename, 'r') as f:
        content = f.read()
    
    current_table = None
    columns = []
    
    for line in content.split('\n'):
        line = line.strip()
        if line.startswith('CREATE TABLE'):
            m = re.search(r'CREATE TABLE (?:IF NOT EXISTS\s+)?(?:("[^"]+"|\w+)\.)?("([^"]+)"|\w+)', line, re.IGNORECASE)
            if m:
                current_table = m.group(3) if m.group(3) else m.group(2)
                columns = []
        elif current_table and line.startswith(');'):
            tables[current_table] = columns
            current_table = None
        elif current_table and line:
            m = re.match(r'^"([^"]+)"\s+(.*)', line)
            if m:
                col_name = m.group(1)
                col_def = m.group(2).rstrip(',')
                columns.append((col_name, col_def))
    return tables

v1 = get_tables('old_schema.sql')
v2 = get_tables('server/schema.sql')

for t in v2:
    if t not in v1:
        print(f"-- New table: {t} (Please create this table manually if needed)")
    else:
        v1_cols = {c[0]: c[1] for c in v1[t]}
        v2_cols = {c[0]: c[1] for c in v2[t]}
        
        for col, definition in v2_cols.items():
            if col not in v1_cols:
                print(f'ALTER TABLE "public"."{t}" ADD COLUMN "{col}" {definition};')

