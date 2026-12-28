"""SCM City. Single WebSocket room and persistent multiplayer profiles."""
import asyncio, json, math, os, re, secrets, sqlite3, time
from pathlib import Path
from http import HTTPStatus
from websockets.asyncio.server import serve
from websockets.exceptions import ConnectionClosed

PRICES = (0, 3600, 8400, 0, 6500, 15000)
SPEED = (32, 29, 48, 23, 39, 26)
START = (0, 0)
TARGETS = [(25, -5), (93, -23), (-48, 5), (4, -93), (184, -99),
           (-94, -112), (4, -202), (195, 4), (284, -195), (-190, 3)]
LAND = [(96, 0), (192, -96), (0, -192), (-192, -96), (-96, 0), (0, 0)]
SEA = [(92, 83), (218, 210), (20, 360), (-182, 199), (-90, 75), (0, 37)]

def valid(x, z, v):
    if v >= 3:
        return z >= 26 and max(abs(x), abs(z)) < 1000000
    if abs(x) > 478 or z < -766 or z > 18:
        return False
    return (abs(x - round(x/96)*96) <= 16 or abs(z - round(z/96)*96) <= 16)

class Room:
    def __init__(self, path):
        self.db = sqlite3.connect(path, isolation_level=None)
        self.db.execute("PRAGMA journal_mode=WAL")
        self.db.execute("CREATE TABLE IF NOT EXISTS profiles (token TEXT PRIMARY KEY, profile TEXT NOT NULL)")
        self.peers = {}
        self.drones = [[3, 0.] for _ in TARGETS]

    def save(self, p):
        self.db.execute("INSERT OR REPLACE INTO profiles VALUES(?,?)",
                        (p['token'], json.dumps({k:p[k] for k in ('cash','own','step','laps')})))

    def login(self, data):
        key = str(data.get('token',''))
        row = self.db.execute("SELECT profile FROM profiles WHERE token=?", (key,)).fetchone()
        if row and any(p['token'] == key for p in self.peers.values()):
            raise ValueError("Профиль уже в игре")
        profile = json.loads(row[0]) if row else dict(cash=5000,own=[0,3],step=[0,0],laps=[0,0])
        now = time.monotonic()
        p = dict(**profile, token=key if row else secrets.token_urlsafe(32),
                 id=secrets.token_hex(5),name=re.sub(r'[^\w-]','',str(data.get('name','')))[:14] or 'Пилот',
                 x=0., z=0., a=0., v=-1, hp=100, last=now, fire=0., hurt=now, credit=1., ride=0.)
        self.save(p)
        return p

    def snapshot(self,p):
        return dict(t='me',**{k:p[k] for k in ('cash','own','step','laps','hp','v','x','z')})

    def act(self,p,d,now):
        t = d.get('t')
        i = d.get('i',-1)
        if type(i) is not int:
            return
        if t == 'move':
            x,z,a = (float(d[k]) for k in ('x','z','a'))
            if not all(map(math.isfinite,(x,z,a))):
                return
            speed = 9 if p['v']<0 else SPEED[p['v']]+2
            budget = min(speed*1.1,p['credit']+(now-p['last'])*speed)
            dist = math.hypot(x-p['x'],z-p['z'])
            if dist > budget or not valid(x,z,p['v']):
                return dict(t='correct',x=p['x'],z=p['z'],v=p['v'])
            p.update(x=x,z=z,a=a%math.tau,last=now,credit=budget-dist)
            mode = int(p['v']>=3)
            goal = (SEA if mode else LAND)[p['step'][mode]]
            if math.hypot(x-goal[0],z-goal[1]) < (14 if mode else 9):
                p['step'][mode] = (p['step'][mode]+1)%6
                if not p['step'][mode]:
                    p['laps'][mode] += 1
                p['cash'] += 500 if p['step'][mode] else 2000
                self.save(p)
                return self.snapshot(p)
        elif t == 'ride' and -1 <= i < len(PRICES) and now-p['ride']>.35:
            x,z = p['x'],p['z']
            if i>=3 and p['v']<3 and z<10:
                return dict(t='error',msg='Подойди к воде')
            if p['v']>=3 and i<3 and (z>43 or abs(x)>478):
                return dict(t='error',msg='Вернись к набережной')
            if i>=0 and i not in p['own']:
                if p['cash'] < PRICES[i]:
                    return dict(t='error',msg='Недостаточно E')
                p['cash'] -= PRICES[i]
                p['own'].append(i)
                self.save(p)
            if i>=3 and p['v']<3:
                z=33.
            elif i<3 and p['v']>=3:
                z=14.
            p.update(v=i,z=z,last=now,credit=3.,ride=now)
            return self.snapshot(p)
        elif t == 'hit' and 0<=i<len(TARGETS) and p['v']==-1 and now-p['fire']>=.16:
            dx,dz = TARGETS[i][0]-p['x'], TARGETS[i][1]-p['z']
            dist = math.hypot(dx,dz)
            drone = self.drones[i]
            if drone[0] and dist < 59 and dx*math.sin(p['a'])-dz*math.cos(p['a'])>.78*dist:
                for s in range(1,30):
                    if not valid(p['x']+dx*s/30,p['z']+dz*s/30,-1):
                        return
                p['fire']=now
                drone[0]-=1
                if not drone[0]:
                    drone[1]=now+18
                    p['cash']+=700
                    self.save(p)
                    return self.snapshot(p)

    async def connect(self, ws):
        try:
            d=json.loads(await asyncio.wait_for(ws.recv(),8))
            if not isinstance(d,dict) or d.get('t')!='join' or len(self.peers)>=24:
                return
            p=self.login(d)
            self.peers[ws]=p
            await ws.send(json.dumps(dict(self.snapshot(p),t='join',id=p['id'],token=p['token'])))
            tick=time.monotonic()
            count=0
            async for msg in ws:
                now=time.monotonic()
                if now-tick>=1:
                    tick,count=now,0
                count+=1
                if count>50:
                    return
                d=json.loads(msg)
                if isinstance(d,dict):
                    reply=self.act(p,d,now)
                    if reply:
                        await ws.send(json.dumps(reply))
        except (ConnectionClosed,ValueError,TypeError,KeyError,TimeoutError,OverflowError):
            pass
        finally:
            self.peers.pop(ws,None)

    async def loop(self):
        from websockets.asyncio.server import broadcast
        while True:
            await asyncio.sleep(.1)
            now=time.monotonic()
            for drone in self.drones:
                if not drone[0] and now>=drone[1]:
                    drone[:]=[3,0.]
            if not self.peers:
                continue
            for ws,p in list(self.peers.items()):
                if p['v']<0 and now-p['hurt']>2 and any(
                    self.drones[i][0] and math.hypot(x-p['x'],z-p['z'])<13
                    for i,(x,z) in enumerate(TARGETS)):
                    p['hurt']=now
                    p['hp']-=10
                    if p['hp']<=0:
                        p.update(x=0.,z=0.,hp=100)
                    broadcast([ws],json.dumps(self.snapshot(p)))
            players=[{k:p[k] for k in ('id','name','x','z','a','v','hp','fire')} for p in self.peers.values()]
            broadcast(self.peers,json.dumps(dict(t='world',players=players,drones=[r[0] for r in self.drones])))

def health(conn,request):
    if request.path in ('/','/api/health') and 'Upgrade' not in request.headers:
        return conn.respond(HTTPStatus.OK,'{"ok":true,"game":"SCM City","protocol":1}\n')
    if request.path not in ('/','/city','/api/health'):
        return conn.respond(HTTPStatus.NOT_FOUND,'Not found\n')

async def main():
    directory=Path(os.getenv("DATA_DIR","data"))
    directory.mkdir(exist_ok=True,parents=True)
    room=Room(directory/"city-online.sqlite")
    async with serve(room.connect,'0.0.0.0',int(os.getenv("PORT","3000")),process_request=health,max_size=2048):
        print('SCM City • room ready',flush=True)
        await room.loop()

if __name__=='__main__':
    asyncio.run(main())
