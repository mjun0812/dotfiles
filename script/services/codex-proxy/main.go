// Codexの同期質問を、TUIが自動回答しない形で中継する。
package main

import (
	"bytes"
	"context"
	"encoding/json"
	"errors"
	"log"
	"net"
	"net/http"
	"os"
	"os/signal"
	"path/filepath"
	"syscall"

	"github.com/coder/websocket"
)

const question = "item/tool/requestUserInput"
const maxMessage = 128 << 20 // Codex RemoteWebSocketと同じ上限。

func main() {
	home, err := os.UserHomeDir()
	if err != nil {
		log.Fatal(err)
	}
	socket := filepath.Join(home, ".local/share/codex-proxy/proxy.sock")
	daemon := filepath.Join(home, ".codex/app-server-control/app-server-control.sock")
	// サービスが強制終了したときに残るソケットを除く。
	if err := os.Remove(socket); err != nil && !os.IsNotExist(err) {
		log.Fatal(err)
	}
	listener, err := net.Listen("unix", socket)
	if err != nil {
		log.Fatal(err)
	}
	client := &http.Client{Transport: &http.Transport{
		DialContext: func(ctx context.Context, _, _ string) (net.Conn, error) {
			return (&net.Dialer{}).DialContext(ctx, "unix", daemon)
		},
	}}
	ctx, stop := signal.NotifyContext(context.Background(), os.Interrupt, syscall.SIGTERM)
	defer stop()
	go func() {
		<-ctx.Done()
		listener.Close()
	}()
	err = http.Serve(listener, http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		server, _, err := websocket.Dial(r.Context(), "ws://localhost/rpc", &websocket.DialOptions{HTTPClient: client})
		if err != nil {
			http.Error(w, err.Error(), http.StatusBadGateway)
			log.Print(err)
			return
		}
		defer server.CloseNow()
		tui, err := websocket.Accept(w, r, nil)
		if err != nil {
			return
		}
		defer tui.CloseNow()
		server.SetReadLimit(maxMessage)
		tui.SetReadLimit(maxMessage)
		go relay(r.Context(), tui, server, false)
		relay(r.Context(), server, tui, true)
	}))
	if err != nil && !errors.Is(err, net.ErrClosed) {
		log.Fatal(err)
	}
}

func relay(ctx context.Context, src, dst *websocket.Conn, toTUI bool) {
	defer dst.Close(websocket.StatusNormalClosure, "")
	for {
		typ, data, err := src.Read(ctx)
		if err != nil {
			return
		}
		if toTUI && typ == websocket.MessageText && bytes.Contains(data, []byte(question)) {
			data = blockQuestion(data)
		}
		if dst.Write(ctx, typ, data) != nil {
			return
		}
	}
}

func blockQuestion(data []byte) []byte {
	var msg map[string]json.RawMessage
	if json.Unmarshal(data, &msg) != nil || string(msg["method"]) != `"`+question+`"` {
		return data
	}
	var params map[string]json.RawMessage
	if json.Unmarshal(msg["params"], &params) != nil || string(params["isBlocking"]) != "false" {
		return data
	}
	params["isBlocking"] = json.RawMessage("true")
	msg["params"], _ = json.Marshal(params)
	result, _ := json.Marshal(msg)
	return result
}
