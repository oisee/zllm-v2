CLASS zcl_llm_05_http_handler DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_http_extension.

ENDCLASS.

CLASS zcl_llm_05_http_handler IMPLEMENTATION.

  METHOD if_http_extension~handle_request.
    DATA(lv_n) = cl_abap_char_utilities=>newline.

    DATA(lv_html) =
      |<!DOCTYPE html>{ lv_n }| &&
      |<html><head>{ lv_n }| &&
      |<meta charset="UTF-8"><title>ZLLM Terminal</title>{ lv_n }| &&
      |<link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/xterm@5.3.0/css/xterm.css"/>{ lv_n }| &&
      |<style>{ lv_n }| &&
      |*\{box-sizing:border-box\}{ lv_n }| &&
      |body\{margin:0;padding:20px;background:#0d1117;min-height:100vh;font-family:monospace\}{ lv_n }| &&
      |#terminal\{height:calc(100vh - 40px);border:1px solid #30363d;border-radius:6px\}{ lv_n }| &&
      |</style>{ lv_n }| &&
      |</head><body>{ lv_n }| &&
      |<div id="terminal"></div>{ lv_n }| &&
      |<script src="https://cdn.jsdelivr.net/npm/xterm@5.3.0/lib/xterm.js"></script>{ lv_n }| &&
      |<script src="https://cdn.jsdelivr.net/npm/xterm-addon-fit@0.8.0/lib/xterm-addon-fit.js"></script>{ lv_n }| &&
      |<script>{ lv_n }| &&
      |const APC="/sap/bc/apc/sap/zllm_agent";{ lv_n }| &&
      |let ws,input="";{ lv_n }| &&
      |const fit=new FitAddon.FitAddon();{ lv_n }| &&
      |const term=new Terminal(\{cursorBlink:true,fontFamily:'"Fira Code",monospace',fontSize:14,{ lv_n }| &&
      |theme:\{background:'#0d1117',foreground:'#c9d1d9',cursor:'#58a6ff',cyan:'#39c5cf',green:'#3fb950',yellow:'#d29922',red:'#ff7b72'\}\});{ lv_n }| &&
      |term.loadAddon(fit);term.open(document.getElementById('terminal'));fit.fit();{ lv_n }| &&
      |window.addEventListener('resize',()=>fit.fit());{ lv_n }| &&
      |function connect()\{{ lv_n }| &&
      |const url=(location.protocol==='https:'?'wss:':'ws:')+'//'+location.host+APC;{ lv_n }| &&
      |term.writeln('\\x1b[2mConnecting...\\x1b[0m');{ lv_n }| &&
      |ws=new WebSocket(url);{ lv_n }| &&
      |ws.onopen=()=>\{term.writeln('\\x1b[32mConnected\\x1b[0m\\r\\n');prompt()\};{ lv_n }| &&
      |ws.onmessage=(e)=>term.write(e.data.replace(/\\n/g,'\\r\\n'));{ lv_n }| &&
      |ws.onclose=()=>\{term.writeln('\\r\\n\\x1b[31mDisconnected\\x1b[0m');ws=null;setTimeout(connect,3000)\};{ lv_n }| &&
      |ws.onerror=()=>term.writeln('\\x1b[31mConnection error\\x1b[0m');{ lv_n }| &&
      |\}{ lv_n }| &&
      |function prompt()\{term.write('\\x1b[36m> \\x1b[0m')\}{ lv_n }| &&
      |function send(text)\{if(ws&&ws.readyState===1)ws.send(text)\}{ lv_n }| &&
      |term.onData((data)=>\{{ lv_n }| &&
      |if(data==='\\r')\{term.writeln('');if(input.trim())send(input);input='';prompt()\}{ lv_n }| &&
      |else if(data==='\\x7f')\{if(input.length>0)\{input=input.slice(0,-1);term.write('\\b \\b')\}\}{ lv_n }| &&
      |else if(data>='\\x20')\{input+=data;term.write(data)\}{ lv_n }| &&
      |\});{ lv_n }| &&
      |term.writeln('\\x1b[1;36m+'+('='.repeat(58))+'+\\x1b[0m');{ lv_n }| &&
      |term.writeln('\\x1b[1;36m\|          ZLLM Research Terminal                          \|\\x1b[0m');{ lv_n }| &&
      |term.writeln('\\x1b[1;36m\|          Type your question and press Enter              \|\\x1b[0m');{ lv_n }| &&
      |term.writeln('\\x1b[1;36m+'+('='.repeat(58))+'+\\x1b[0m\\r\\n');{ lv_n }| &&
      |connect();{ lv_n }| &&
      |</script></body></html>|.

    server->response->set_header_field( name = 'Content-Type' value = 'text/html; charset=utf-8' ).
    server->response->set_cdata( lv_html ).
  ENDMETHOD.

ENDCLASS.