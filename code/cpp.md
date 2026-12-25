# C, C++ and shaders

**Set up:** CMake with checked-in presets, an explicit language standard and builds outside the source
tree. Pin the compiler and SDK used in CI. Copy [`.clang-format`](../configs/cpp/.clang-format) and
[`.clang-tidy`](../configs/cpp/.clang-tidy).

**Check:** `cmake --workflow --preset ci`, which configures, builds with warnings as errors, runs
clang-tidy and runs the tests.

## Rules

- The full house layout applies, banner comments included, in headers as well as sources.
- Types are `PascalCase`. Functions and variables are `lower_snake_case`, and private members end in `_`.
  Put the unit in the name: `frequency_hz`, `ramp_frames`.
- Own everything with RAII: smart pointers, containers, scoped locks. No bare `new` or `delete`.
- A function that takes a buffer takes its size, says whether that counts bytes, elements or frames,
  and says what null and zero mean. Check sizes for overflow before using them.
- Use fixed-width types in files, protocols and public interfaces.
- Run the tests with the address and undefined-behavior sanitizers, and the thread sanitizer where
  there are threads.
- Tests use CTest and cover the optimized build that ships.

```cpp
/*
 * Copyright (c) 2026 James Maes (KofTwentyTwo)
 * SPDX-License-Identifier: MIT
 */

#ifndef K22_GAIN_RAMP_HPP
#define K22_GAIN_RAMP_HPP

#include <algorithm>
#include <cstddef>
#include <cstdint>
#include <span>

namespace k22
{
/*******************************************************************************
 ** Moves the volume gradually, because a sudden change is heard as a click.
 *******************************************************************************/
class GainRamp
{
 public:
   /*******************************************************************************
    ** Takes the length in frames, so that a ramp lasts as long in stereo as in mono.
    *******************************************************************************/
   explicit GainRamp(std::uint32_t ramp_frames)
      : ramp_frames_(std::max(ramp_frames, 1U))
   {
   }



   /*******************************************************************************
    ** Starts from the gain in use now, even when an earlier ramp has not finished.
    *******************************************************************************/
   void set_target(float target_gain) noexcept
   {
      target_gain_ = target_gain;
      frames_left_ = ramp_frames_;
      step_per_frame_ = (target_gain - gain_) / static_cast<float>(ramp_frames_);
   }



   /*******************************************************************************
    ** Applies the ramp to interleaved samples. Returns false, and changes nothing, when
    ** the samples do not divide evenly into frames.
    *******************************************************************************/
   [[nodiscard]] bool process(std::span<float> samples, std::size_t channel_count) noexcept
   {
      if(channel_count == 0 || samples.size() % channel_count != 0)
      {
         return (false);
      }

      /////////////////////////////////////////////////////////////////////
      // the audio driver is waiting for this loop, so nothing in it may //
      // allocate, lock, log or touch a file.                            //
      /////////////////////////////////////////////////////////////////////
      for(std::size_t first = 0; first < samples.size(); first += channel_count)
      {
         advance_one_frame();
         for(float& sample : samples.subspan(first, channel_count))
         {
            sample *= gain_;
         }
      }

      return (true);
   }



 private:
   std::uint32_t ramp_frames_;
   std::uint32_t frames_left_ = 0;
   float gain_ = 1.0F;
   float target_gain_ = 1.0F;
   float step_per_frame_ = 0.0F;



   /*******************************************************************************
    ** Lands exactly on the target, because adding small steps never quite gets there.
    *******************************************************************************/
   void advance_one_frame() noexcept
   {
      if(frames_left_ == 0)
      {
         return;
      }

      frames_left_--;
      gain_ = frames_left_ == 0 ? target_gain_ : gain_ + step_per_frame_;
   }
};
}

#endif
```

## A library other languages call

Expose a small C interface: opaque handles, explicit sizes, status codes. Document who frees what,
which threads may call, and how versions are checked. No C++ exception or standard library type
crosses it.

The header is plain C:

```c
/*******************************************************************************
 ** One ramp. Only the library knows what is inside.
 *******************************************************************************/
typedef struct k22_ramp k22_ramp;



/*******************************************************************************
 ** The numbers are part of the interface, so one is never given a new meaning.
 *******************************************************************************/
typedef int32_t k22_status;
#define K22_OK INT32_C(0)
#define K22_INVALID_ARGUMENT INT32_C(1)
#define K22_OUT_OF_MEMORY INT32_C(2)



/*******************************************************************************
 ** Creates a ramp that the caller owns and releases with k22_ramp_free.
 *******************************************************************************/
K22_API k22_status k22_ramp_create(uint32_t ramp_frames, k22_ramp** destination);



/*******************************************************************************
 ** Applies the ramp to frame_count frames, each holding channel_count samples.
 ** Samples may be null only when frame_count is zero. One thread at a time.
 *******************************************************************************/
K22_API k22_status k22_ramp_process(k22_ramp* ramp, float* samples, size_t frame_count, size_t channel_count);



/*******************************************************************************
 ** Releases a ramp. Null is allowed, so cleanup code needs no check.
 *******************************************************************************/
K22_API void k22_ramp_free(k22_ramp* ramp);
```

The source checks its arguments and nothing else:

```cpp
/*******************************************************************************
 ** Checks everything a caller in another language could get wrong, then hands over.
 *******************************************************************************/
k22_status k22_ramp_process(k22_ramp* ramp, float* samples, size_t frame_count, size_t channel_count)
{
   if(ramp == nullptr || channel_count == 0 || (samples == nullptr && frame_count != 0))
   {
      return (K22_INVALID_ARGUMENT);
   }

   ///////////////////////////////////////////////////////////////////
   // a huge frame count would wrap around to a small size and pass //
   // every later check, so catch it before multiplying.            //
   ///////////////////////////////////////////////////////////////////
   if(frame_count > SIZE_MAX / channel_count)
   {
      return (K22_INVALID_ARGUMENT);
   }

   const std::span<float> all_samples(samples, frame_count * channel_count);
   return (ramp->gain.process(all_samples, channel_count) ? K22_OK : K22_INVALID_ARGUMENT);
}
```

## Code with a deadline

An audio or driver callback does arithmetic and nothing else. Allocate before it starts, and do no
locking, logging, file work or device lookup inside it. State the time budget. Decide what happens
when it runs late. Test with uneven block sizes and restarts.

## Shaders

- HLSL and Metal follow the same layout, names, headers and comments.
- State the space and unit of every input: pixels, normalized, linear or sRGB.
- Keep structures shared with the CPU in one header, with their padding written out.
- Compile every shader in CI, and compare a rendered test image within a stated tolerance.

```hlsl
/*
 * Copyright (c) 2026 James Maes (KofTwentyTwo)
 * SPDX-License-Identifier: MIT
 */

/*******************************************************************************
 ** Matches MeterConstants in meter_constants.h, padding included.
 *******************************************************************************/
cbuffer MeterConstants : register(b0)
{
   float2 size_in_pixels;

   /////////////////////////////////
   // 0 is silent, 1 is clipping. //
   /////////////////////////////////
   float level;
   float unused_padding;

   ///////////////////////////////////////
   // both colors are linear, not sRGB. //
   ///////////////////////////////////////
   float4 fill_color;
   float4 track_color;
};



/*******************************************************************************
 ** Fills the meter from the left. The position runs from 0 to 1 across the bar.
 *******************************************************************************/
float4 draw_meter(float4 screen_position : SV_Position, float2 bar_position : TEXCOORD0) : SV_Target
{
   ////////////////////////////////////////////////////////////////////
   // soften the edge across one pixel, so that a slow change glides //
   // rather than jumping from one pixel to the next.                //
   ////////////////////////////////////////////////////////////////////
   float pixels_from_edge = (level - bar_position.x) * size_in_pixels.x;
   float covered = saturate(pixels_from_edge + 0.5);

   return (lerp(track_color, fill_color, covered));
}
```
