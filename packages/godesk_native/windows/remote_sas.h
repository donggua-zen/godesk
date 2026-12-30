// SPDX-License-Identifier: GPL-3.0-only
// Based on OpenRemote original portions. Copyright (c) 2026 pepedd864. Modified for GoDesk 2026-12-30.
// See LICENSE and NOTICE (GPLv3 section 7(b) attribution). No warranty.
// Third-party materials retain their own licenses. See THIRD_PARTY.md.

// Ctrl+Alt+Del for a viewer (input kind "sas"): only a service may raise
// the secure attention sequence, so the GoDesk service (internal/winsvc)
// calls SendSAS when asked on its pipe. Sessions offer it ("sas" in their
// session-state `supports`) while that service is running.
#ifndef GODESK_NATIVE_REMOTE_SAS_H_
#define GODESK_NATIVE_REMOTE_SAS_H_

#ifndef NOMINMAX
#define NOMINMAX
#endif
#include <windows.h>

#pragma comment(lib, "advapi32.lib")

#include <string>
#include <thread>

#include "remote_service.h"

namespace godesk_native::sas {

inline void Send(DWORD helper, const std::string& lease, DeskObservation observation, void (*report)(const std::string&)) {
  std::thread([helper, lease, observation, report] {
    report(service_pipe::Call("{\"sas\":true,\"helper\":" + std::to_string(helper) + "}", &observation, false, lease));
  }).detach();
}

}  // namespace godesk_native::sas
#endif
