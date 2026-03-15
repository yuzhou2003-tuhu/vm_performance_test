import pexpect

def run_ssh(host, password, command):
    cmd = f'ssh -o StrictHostKeyChecking=no root@{host} "{command}"'
    child = pexpect.spawn(cmd, encoding='utf-8', timeout=10)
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

print("--- CURRENT NGINX UPSTREAM ---")
print(run_ssh('121.89.95.93', 'TuhuSecurePassword123!', 'cat /etc/nginx/conf.d/stress-server.conf'))
