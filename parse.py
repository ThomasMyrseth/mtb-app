import re
import sys

def parse_schema(filepath):
    with open(filepath, "r") as f:
        content = f.read()
    
    tables = {}
    current_table = None
    
    # Matches CREATE TABLE IF NOT EXISTS "schema"."table" (
    create_table_pattern = re.compile(r"CREATE TABLE( IF NOT EXISTS)? (?:\"[a-zA-Z0-9_]+\"\.)?\"([a-zA-Z0-9_]+)\" \(")
    
    lines = content.split("\n")
    in_table = False
    
    for line in lines:
        if not in_table:
            m = create_table_pattern.search(line)
            if m:
                current_table = m.group(2)
                tables[current_table] = []
                in_table = True
        else:
            if line.startswith(");") or line == ");":
                in_table = False
                current_table = None
            else:
                if current_table:
                    tables[current_table].append(line.strip())
                    
    # Parse FK constraints
    # ALTER TABLE ONLY "public"."table" ADD CONSTRAINT "name" FOREIGN KEY (...) REFERENCES ...
    fk_pattern = re.compile(r'ALTER TABLE(?: ONLY)? (?:\"[a-zA-Z0-9_]+\"\.)?\"([a-zA-Z0-9_]+)\" ADD CONSTRAINT \"([a-zA-Z0-9_]+)\" FOREIGN KEY (.+);')
    fks = {}
    
    for line in lines:
        m = fk_pattern.search(line)
        if m:
            table = m.group(1)
            constraint_name = m.group(2)
            fk_def = m.group(3)
            if table not in fks:
                fks[table] = {}
            fks[table][constraint_name] = fk_def
            
    return tables, fks

old_tables, old_fks = parse_schema("old_schema.sql")
new_tables, new_fks = parse_schema("server/schema.sql")

for table in new_tables:
    if table not in old_tables:
        print(f"NEW TABLE: {table}")
        print("\n".join(new_tables[table]))
        print()
    else:
        old_cols = set(old_tables[table])
        new_cols = set(new_tables[table])
        
        added_cols = new_cols - old_cols
        removed_cols = old_cols - new_cols
        
        if added_cols or removed_cols:
            print(f"MODIFIED TABLE: {table}")
            if added_cols:
                print("  ADDED:")
                for c in added_cols:
                    print(f"    {c}")
            if removed_cols:
                print("  REMOVED:")
                for c in removed_cols:
                    print(f"    {c}")
            print()

print("FOREIGN KEYS:")
for table in new_fks:
    if table not in old_fks:
        for fk_name, fk_def in new_fks[table].items():
            print(f"NEW FK on {table}: CONSTRAINT {fk_name} FOREIGN KEY {fk_def}")
    else:
        for fk_name, fk_def in new_fks[table].items():
            if fk_name not in old_fks[table]:
                print(f"NEW FK on {table}: CONSTRAINT {fk_name} FOREIGN KEY {fk_def}")
            elif old_fks[table][fk_name] != fk_def:
                print(f"MODIFIED FK on {table}: CONSTRAINT {fk_name} FOREIGN KEY {fk_def} (was {old_fks[table][fk_name]})")

