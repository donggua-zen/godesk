// SPDX-License-Identifier: GPL-3.0-only
// Based on OpenRemote original portions. Copyright (c) 2026 pepedd864. Modified for GoDesk 2026-12-30.
// See LICENSE and NOTICE (GPLv3 section 7(b) attribution). No warranty.
// Third-party materials retain their own licenses. See THIRD_PARTY.md.

#ifndef GODESK_NATIVE_REMOTE_CLIPBOARD_H_
#define GODESK_NATIVE_REMOTE_CLIPBOARD_H_

#include <flutter/encodable_value.h>

#include <cstddef>
#include <optional>
#include <string>

namespace godesk_native::remote_clipboard {

constexpr size_t kImageLimit = 8 << 20;
constexpr size_t kFrameLimit = (kImageLimit + 2) / 3 * 4 + 1024;

std::string Revision();
std::optional<flutter::EncodableMap> Read();
std::optional<std::string> Write(const flutter::EncodableMap& item);
flutter::EncodableMap Reply(const flutter::EncodableMap& request);
std::string ReadText();
bool WriteText(const std::string& text, const std::string& expected_revision = "");

}  // namespace godesk_native::remote_clipboard
#endif
