"""Test-only PTY driver. Wait for each prompt, then send its scripted writes."""
import errno
import json
import os
import pty
import select
import subprocess
import sys
import time

LEGACY_PROMPT = b'Choose a key, then Enter:'

mode, keys, *cmd = sys.argv[1:]
master, slave = pty.openpty()
if mode == 'narrow':
    import fcntl, struct, termios
    fcntl.ioctl(slave, termios.TIOCSWINSZ, struct.pack('HHHH', 24, 38, 0, 0))
stdout = subprocess.PIPE if mode == 'pipe' else slave
if mode == 'split':
    other, stdout = pty.openpty()
if mode == 'ahead':
    os.write(master, b'2\n')
p = subprocess.Popen(cmd, stdin=slave, stderr=slave, stdout=stdout)
os.close(slave)
if mode == 'split':
    os.close(stdout)
output = b''
try:
    # Arrays describe exact writes per permission screen, including delayed
    # fragments. The help browser and CLI child still read whole lines.
    screens = json.loads(keys) if keys.startswith('[') else keys
    for key in screens:
        while b'Choose a key:' not in output and LEGACY_PROMPT not in output:
            assert select.select([master], [], [], 4)[0], 'no prompt: ' + repr(output)
            chunk = os.read(master, 4096)
            assert chunk, 'closed before prompt: ' + repr(output)
            output += chunk
        sys.stderr.buffer.write(output)
        if isinstance(key, list):
            chunks = key
        else:
            chunks = [key + ('\n' if LEGACY_PROMPT in output else '')]
        output = b''
        for i, chunk in enumerate(chunks):
            if i:
                # Burst writes target the 50 ms queue check; other fragments arrive later.
                time.sleep(0.03 if mode == 'burst' else 0.15)
            os.write(master, chunk.encode())
    deadline = time.monotonic() + 5
    terminals = [master, other] if mode == 'split' else [master]
    while terminals:
        assert time.monotonic() < deadline, 'terminal stalled: ' + keys + ' ' + repr(output)
        ready = select.select(terminals, [], [], 0.05)[0]
        if not ready and p.poll() is not None:
            break
        for fd in ready:
            try:
                chunk = os.read(fd, 4096)
            except OSError as err:
                if err.errno != errno.EIO:
                    raise
                chunk = b''
            if not chunk:
                terminals.remove(fd)
            elif fd == master:
                output += chunk
            else:
                sys.stdout.buffer.write(chunk)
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
    if mode == 'split':
        os.close(other)
