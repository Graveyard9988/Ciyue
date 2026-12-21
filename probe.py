import ssl,http.server as h,threading,time,base64
class H(h.BaseHTTPRequestHandler):
 def do_GET(self):
  print(self.server.server_port,self.path,flush=True)
  if self.path=='/control':
   self.send_response(204);self.end_headers();return
  if self.server.server_port==8444:
   self.send_error(403);return
  dst={'/allowed':'/next','/next':'/pixel','/denied':'/bounce','/bounce':'https://127.0.0.1:8444/forbidden','/loop':'/loop','/downgrade':'http://localhost:8444/unsafe'}
  if self.path in dst:
   self.send_response(302);self.send_header('Location',dst[self.path]);self.end_headers();return
  self.send_response(200)
  if self.path=='/':
   self.send_header('Content-Type','text/html; charset=utf-8');self.end_headers()
   self.wfile.write(b"""<html><body>WebView test<img src="/allowed" onload="new Image().src='/rendered'"><img src="/denied"><img src="/loop"><img src="/downgrade"><img src="https://127.0.0.1:8444/direct"></body></html>""")
  else:
   self.send_header('Content-Type','image/png');self.end_headers()
   self.wfile.write(base64.b64decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII='))
ctx=ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER);ctx.load_cert_chain('cert.pem','key.pem')
for port in (8443,8444):
 server=h.ThreadingHTTPServer(('127.0.0.1',port),H)
 server.socket=ctx.wrap_socket(server.socket,server_side=True)
 threading.Thread(target=server.serve_forever,daemon=True).start()
time.sleep(300)
