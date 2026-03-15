import pexpect

def run_ssh(host, password, command):
    cmd = f'ssh -o StrictHostKeyChecking=no root@{host} "{command}"'
    child = pexpect.spawn(cmd, encoding='utf-8', timeout=15)
    out = ""
    while True:
        idx = child.expect(['[P|p]assword:', pexpect.EOF, pexpect.TIMEOUT])
        if idx == 0:
            child.sendline(password)
        elif idx == 1:
            out += child.before
            return out
        else:
            out += child.before
            return out + "\nTIMEOUT"

cmds = [
    "sed -i 's/172.16.0.204/172.16.0.208/g' /etc/nginx/conf.d/stress-server.conf",
    "sed -i 's/172.16.0.205/172.16.0.207/g' /etc/nginx/conf.d/stress-server.conf",
    "nginx -t && systemctl reload nginx",
    "curl -s http://172.16.0.208:8000/api/health",
    "curl -s http://172.16.0.207:8000/api/health",
]

for c in cmds:
    print(f"--- RUNNING: {c} ---")
    print(run_ssh('121.89.95.93', 'TuhuSecurePassword123!', c))

