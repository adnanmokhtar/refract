import ast, re, sys
IO = re.compile(r'(^|\.)(Variable\.get|get_connection|get_secret\w*|urlopen|create_engine|connect|execute|query|read_sql\w*|'
                r'read_csv|read_parquet|read_json|client|resource|listdir|scandir|glob|sleep|run|check_output)$|^(requests|httpx|boto3|'
                r'subprocess|psycopg2?|pymysql|snowflake\.connector|google\.cloud\.\w+)\.|^open$')
for path in open(sys.argv[1]).read().split('\n'):
    if not path:
        continue
    try:
        src = open(path, encoding='utf-8', errors='replace').read()
        tree = ast.parse(src)
    except (OSError, SyntaxError) as e:
        print('%s: NOT PARSED (%s): read by hand' % (path, type(e).__name__))
        continue
    stack = list(ast.iter_child_nodes(tree))
    while stack:
        node = stack.pop()
        if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef, ast.Lambda, ast.ClassDef)):
            continue
        if isinstance(node, ast.Call):
            name = ast.get_source_segment(src, node.func) or ''
            if IO.search(name) and not re.search(r'environ\.get$|getenv$', name):
                print('%s:%d: parse-time call %s(…)' % (path, node.lineno, name))
        stack.extend(ast.iter_child_nodes(node))
