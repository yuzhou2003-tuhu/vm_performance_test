import pexpect
import sys

def run_ssh(host, password, command):
    try:
        child = pexpect.spawn(f'ssh -o StrictHostKeyChecking=no root@{host} "{command}"', encoding='utf-8', timeout=10)
        idx = child.expect(['[P|p]assword:', pexpect.EOF, pexpect.TIMEOUT])
        if idx == 0:
            child.sendline(password)
            child.expect(pexpect.EOF)
            return child.before
        else:
            return child.before
    except Exception as e:
        return str(e)

print("--- NGINX STATUS ---")
print(run_ssh('121.89.95.93', 'TuhuSecurePassword123!', 'systemctl status nginx --no-pager'))
print("--- TEST BACKEND 1 ---")
print(run_ssh('121.89.95.93', 'TuhuSecurePassword123!', 'curl -v http://172.16.0.204:8000/api/health'))
print("--- TEST BACKEND 2 ---")
print(run_ssh('121.89.95.93', 'TuhuSecurePassword123!', 'curl -v http://172.16.0.205:8000/api/health'))
