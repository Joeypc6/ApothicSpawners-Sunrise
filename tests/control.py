import json
import pathlib
import socket
import sys

ROOT = pathlib.Path(__file__).parent

def call(line, strict=True):
    with socket.socket(socket.AF_UNIX) as conn:
        conn.settimeout(15)
        conn.connect(str(ROOT/'ctl.sock'))
        conn.sendall((line+'\n').encode())
        data = json.loads(conn.makefile().readline())
    if strict and (data.get('ok') is False or data.get('success') is False or data.get('error')):
        raise RuntimeError((line, data))
    return data

if __name__=='__main__':
    print(json.dumps(call(' '.join(sys.argv[1:]), False), indent=2))
