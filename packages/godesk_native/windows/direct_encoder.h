// SPDX-License-Identifier: GPL-3.0-only
// Based on OpenRemote original portions. Copyright (c) 2026 pepedd864. Modified for GoDesk 2026-12-30.
// See LICENSE and NOTICE (GPLv3 section 7(b) attribution). No warranty.
// Third-party materials retain their own licenses. See THIRD_PARTY.md.

#pragma once

#include <cstddef>
#include <cstdint>
#include <functional>

#include <d3d11.h>

namespace godesk_native::media_internal {

// An H.264 or H.265 encoder on the graphics vendor's own interface rather than its
// Media Foundation transform. One call takes one picture and returns it
// encoded.
class DirectEncoder {
 public:
  using Output = std::function<void(const uint8_t*, size_t)>;

  virtual ~DirectEncoder() = default;
  // Finishes with the input texture before returning, so the caller can reuse
  // it. The texture stays on the GPU. After false, use another encoder.
  virtual bool Encode(ID3D11Texture2D* texture, int64_t pts, int64_t duration, bool idr, const Output& output) = 0;
  // Applies to the running encoder, without a keyframe.
  virtual bool SetBitrate(int bitrate) = 0;
  // Optional error-resilience hook: invalidates a lost reference frame by its
  // input timestamp (NVENC SDK). Backends that do not support it return false.
  virtual bool InvalidateRefFrames(uint64_t /*timestamp*/) { return false; }
};

}  // namespace godesk_native::media_internal
