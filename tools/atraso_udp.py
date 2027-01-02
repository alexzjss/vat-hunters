"""Atraso de rede de mentira, para testar a dupla numa máquina só. Fica entre o convidado e o anfitrião.
Uso: python3 tools/atraso_udp.py PORTA_DO_CONVIDADO PORTA_DO_ANFITRIAO MS_DE_IDA [VARIACAO_MS] [PERDA_0_A_1]"""
import heapq, random, select, socket, sys, time

inn, out, ms = int(sys.argv[1]), int(sys.argv[2]), float(sys.argv[3])
jitter = float(sys.argv[4]) if len(sys.argv) > 4 else 0.0
loss = float(sys.argv[5]) if len(sys.argv) > 5 else 0.0
near = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); near.bind(("127.0.0.1", inn))
far = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); far.bind(("127.0.0.1", 0))
guest, queue, n = None, [], 0
while True:
    wait = max(0.0, queue[0][0] - time.monotonic()) if queue else 0.5
    for s in select.select([near, far], [], [], wait)[0]:
        try:
            data, at = s.recvfrom(65536)
        except ConnectionResetError:
            continue
        if s is near:
            guest = at
        if random.random() < loss:
            continue
        n += 1
        heapq.heappush(queue, (time.monotonic() + (ms + random.uniform(-jitter, jitter)) / 1000, n, s is near, data))
    while queue and queue[0][0] <= time.monotonic():
        _, _, up, data = heapq.heappop(queue)
        if up:
            far.sendto(data, ("127.0.0.1", out))
        elif guest:
            near.sendto(data, guest)
