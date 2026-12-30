// SPDX-License-Identifier: GPL-3.0-only
// Based on OpenRemote original portions. Copyright (c) 2026 pepedd864. Modified for GoDesk 2026-12-30.
// See LICENSE and NOTICE (GPLv3 section 7(b) attribution). No warranty.
// Third-party materials retain their own licenses. See THIRD_PARTY.md.

package agent

import (
	"encoding/json"

	"github.com/dingd/godesk/internal/hostio"
	sigproto "github.com/dingd/godesk/internal/signal/proto"
	"github.com/pion/webrtc/v4"
)

func (s *hostSession) handleLaunchRequest(incoming peerLaunch) {
	if incoming.peer != s.pc || s.approved.Mode != sigproto.ModeControl || !hostio.ValidLaunchRequest(incoming.message) {
		return
	}
	s.events.sendPeerEvent(Event{Kind: "launch-app", ID: incoming.message.ID, AppID: incoming.message.AppID}, s.pc, &s.activePeer)
}

func (s *hostSession) handleLaunchCommand(data []byte) {
	var reply hostio.LaunchMessage
	if json.Unmarshal(data, &reply) != nil || !hostio.ValidLaunchResult(reply) {
		return
	}
	if s.launch != nil && s.launch.ReadyState() == webrtc.DataChannelStateOpen {
		if body, err := json.Marshal(reply); err == nil {
			_ = s.launch.SendText(string(body))
		}
	}
}
