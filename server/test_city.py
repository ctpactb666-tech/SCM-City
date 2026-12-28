import unittest, time, asyncio,json
from websockets.asyncio.client import connect
from websockets.asyncio.server import serve
from city import Room, health
class Multiplayer(unittest.IsolatedAsyncioTestCase):
    async def test_peers(self):
        r=Room(':memory:')
        async with serve(r.connect,'127.0.0.1',0,process_request=health) as server:
            url='ws://127.0.0.1:%s/city'%server.sockets[0].getsockname()[1]
            async with connect(url) as a, connect(url) as b:
                for c in (a,b):
                    await c.send('{"t":"join","name":"Ivan"}')
                    d=json.loads(await c.recv())
                    self.assertEqual(d['cash'],5000)
                await a.send('{"t":"ride","i":1}')
                self.assertEqual(json.loads(await a.recv())['cash'],1400)
                task=asyncio.create_task(r.loop())
                try:
                    snap=json.loads(await asyncio.wait_for(b.recv(),2))
                    self.assertEqual(len(snap['players']),2)
                    self.assertIn(1,[p['v'] for p in snap['players']])
                    self.assertNotIn('token',str(snap))
                finally:
                    task.cancel()
        r.db.close()
    def test_profile(self):
        r=Room(':memory:')
        p=r.login({})
        now=time.monotonic()+1
        self.assertEqual(r.act(p,dict(t='move',x=96,z=0,a=1),now)['t'],'correct')
        self.assertEqual(r.act(p,dict(t='ride',i=5),now)['t'],'error')
        for s in range(3):
            p['a']=1.4
            r.act(p,dict(t='hit',i=0),now+s)
        self.assertEqual(p['cash'],5700)
        r.act(p,dict(t='ride',i=1),now+4)
        q=r.login(p)
        self.assertEqual(q['cash'],2100)
        self.assertIn(1,q['own'])
        r.db.close()
