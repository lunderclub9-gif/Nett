import os
from datetime import date, timedelta

os.environ['NETT_DB_PATH'] = '/tmp/nett-test.db'
try: os.remove(os.environ['NETT_DB_PATH'])
except FileNotFoundError: pass

from fastapi.testclient import TestClient
from app import app

client_context = TestClient(app)

def client():
    return client_context

def test_health():
    with TestClient(app) as c:
        assert c.get('/health').json()['status'] == 'ok'

def test_idempotent_sync():
    op = {'operation_id':'op-1','record_id':'r-1','kind':'deadline','payload':{'title':'Contrôle'}}
    with TestClient(app) as c:
        assert c.post('/api/sync/push', json=[op]).json()['applied'] == 1
        assert c.post('/api/sync/push', json=[op]).json()['duplicates'] == 1

def test_stock_reservation_and_issue():
    with TestClient(app) as c:
        for typ, qty in [('receipt', 30)]:
            assert c.post('/api/stock/movements', json={'item_id':'resin','location':'depot','movement_type':typ,'quantity':qty}).status_code == 201
        c.post('/api/stock/reservations', json={'item_id':'resin','job_id':'job-1','quantity':20})
        s = c.get('/api/stock/resin').json()
        assert (s['physical'], s['reserved'], s['available']) == (30, 20, 10)
        c.post('/api/stock/movements', json={'item_id':'resin','location':'depot','movement_type':'issue','quantity':5,'job_id':'job-1'})
        s = c.get('/api/stock/resin').json()
        assert s['physical'] == 25
        assert s['reserved'] == 20  # release is an explicit transaction in the client workflow

def test_alert_is_stable():
    expiry = (date.today() + timedelta(days=30)).isoformat()
    with TestClient(app) as c:
        a = c.get(f'/api/alerts/doc-1?expiry={expiry}&notice_days=30').json()
        reminder = next(x for x in a if x['reminder_type'] == 'expiry-30')
        again = c.get(f'/api/alerts/doc-1?expiry={expiry}&notice_days=30').json()
        assert reminder['id'] == next(x for x in again if x['reminder_type'] == 'expiry-30')['id']
