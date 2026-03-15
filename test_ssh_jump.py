import pexpect
def run_ssh_jump(jump, target, password, command):
    cmd = f'ssh -o StrictHostKeyChecking=no -J root@{jump} root@{target} "{command}"'
    child = pexpect.spawn(cmd, encoding='utf-8', timeout=20)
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
print(run_ssh_jump('121.89.95.93', '172.16.0.204', 'TuhuSecurePassword123!', 'yum search python3.11-venv'))
