// SPDX-License-Identifier: GPL-3.0-only
// Based on OpenRemote original portions. Copyright (c) 2026 pepedd864. Modified for GoDesk 2026-12-30.
// See LICENSE and NOTICE (GPLv3 section 7(b) attribution). No warranty.
// Third-party materials retain their own licenses. See THIRD_PARTY.md.

#pragma once

namespace godesk_native {

// Serialized by the texture mutex. A successful wake covers all publications
// until the raster callback begins. A failed wake leaves the next one eligible.
class ViewerTextureNotification {
 public:
  explicit ViewerTextureNotification(bool coalesce) : coalesce_(coalesce) {}

  template <typename Notify>
  void Publish(Notify notify) {
    if (pending_) return;
    const bool accepted = notify();
    pending_ = coalesce_ && accepted;
  }

  void BeginTake() { pending_ = false; }

 private:
  const bool coalesce_;
  bool pending_ = false;
};

}  // namespace godesk_native
