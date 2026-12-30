"""Test-only PTY driver. Never send the next choice until a new screen appears."""
import errno
import os
import pty
import select
import subprocess
import sys
import time

mode, keys, *cmd = sys.argv[1:]
master, slave = pty.openpty()
if mode == 'narrow':
    import fcntl, struct, termios
    fcntl.ioctl(slave, termios.TIOCSWINSZ, struct.pack('HHHH', 24, 38, 0, 0))
p = subprocess.Popen(cmd, stdin=slave, stderr=slave,
                     stdout=subprocess.PIPE if mode == 'pipe' else slave)
os.close(slave)
output = b''
try:
    for key in keys:
        while b'Choose a key, then Enter:' not in output:
            assert select.select([master], [], [], 4)[0], 'no prompt: ' + repr(output)
            output += os.read(master, 4096)
        sys.stderr.buffer.write(output)
        output = b''
        answer = {'+': b'2\n1\n', '!': b'1\n1\n', '-': b'\x04', '#': b'\x1b[200~2\n\x1b[201~',
                  '_': b'\n'}.get(key, key.encode() + b'\n')
        os.write(master, answer)
    deadline = time.monotonic() + 5
    while True:
        assert time.monotonic() < deadline, 'terminal stalled: ' + keys + ' ' + repr(output)
        if not select.select([master], [], [], 0.05)[0]:
            if p.poll() is not None:
                break
            continue
        try:
            chunk = os.read(master, 4096)
        except OSError as err:
            if err.errno == errno.EIO:
                break
            raise
        if not chunk:
            break
        output += chunk
    result = p.communicate(timeout=1)[0]
    sys.stderr.buffer.write(output)
    if result:
        sys.stdout.buffer.write(result)
    sys.exit(p.returncode)
finally:
    if p.poll() is None:
        p.kill()
        p.wait()
    os.close(master)
