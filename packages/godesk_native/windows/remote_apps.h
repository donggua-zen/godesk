// SPDX-License-Identifier: GPL-3.0-only
// Based on OpenRemote original portions. Copyright (c) 2026 pepedd864. Modified for GoDesk 2026-12-30.
// See LICENSE and NOTICE (GPLv3 section 7(b) attribution). No warranty.
// Third-party materials retain their own licenses. See THIRD_PARTY.md.

#ifndef GODESK_NATIVE_REMOTE_APPS_H_
#define GODESK_NATIVE_REMOTE_APPS_H_

#include <functional>
#include <string>

#include <flutter/encodable_value.h>

namespace godesk_native::remote_apps {

// Call on a background thread. Opens a fresh STA for Shell and WIC calls.
flutter::EncodableList Catalog();

struct Outcome {
  std::string status;
  std::string error;
};

Outcome Launch(const std::string& app_id, const std::function<bool()>& authorized);

}  // namespace godesk_native::remote_apps
#endif
