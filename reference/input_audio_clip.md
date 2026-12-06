# An audio clip input control that records short audio clips from the microphone

An audio clip input control that records short audio clips from the
microphone

## Usage

``` r
input_audio_clip(
  id,
  record_label = "Record",
  stop_label = "Stop",
  reset_on_record = TRUE,
  mime_type = NULL,
  audio_bits_per_second = NULL,
  show_mic_settings = TRUE,
  compact = FALSE,
  ...
)
```

## Arguments

- id:

  The input slot that will be used to access the value.

- record_label:

  Display label for the "record" control, or NULL for no label. Default
  is 'Record'.

- stop_label:

  Display label for the "stop" control, or NULL for no label. Default is
  'Stop'.

- reset_on_record:

  Whether to reset the audio clip input value when recording starts. If
  TRUE, the audio clip input value will become NULL at the moment the
  Record button is pressed; if FALSE, the value will not change until
  the user stops recording. Default is TRUE.

- mime_type:

  The MIME type of the audio clip to record. By default, this is NULL,
  which means the browser will choose a suitable MIME type for audio
  recording. Common MIME types include 'audio/webm' and 'audio/mp4'.

- audio_bits_per_second:

  The target audio bitrate in bits per second. By default, this is NULL,
  which means the browser will choose a suitable bitrate for audio
  recording. This is only a suggestion; the browser may choose a
  different bitrate.

- show_mic_settings:

  Whether to show the microphone settings in the settings menu. Default
  is TRUE.

- compact:

  Logical. If `TRUE`, renders a compact inline microphone button
  designed to sit cleanly inside a chat composer toolbar. Defaults to
  `FALSE`.

- ...:

  Additional parameters to pass to the underlying HTML tag.

## Value

An audio clip input control that can be added to a UI definition.

## Examples

``` r
input_audio_clip("voice_clip")
#> <audio-clipper id="voice_clip" class="shiny-audio-clip" data-compact="false" data-reset-on-record="true">
#>   <av-settings-menu slot="settings">
#>     <div class="btn-group">
#>       <button class="btn btn-sm btn-secondary dropdown-toggle px-3 py-2" type="button" aria-label="Microphone settings" data-bs-toggle="dropdown"><svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 16 16" class="bi bi-gear " style="height:1em;width:1em;fill:currentColor;vertical-align:-0.125em;" aria-hidden="true" role="img" ><path d="M8 4.754a3.246 3.246 0 1 0 0 6.492 3.246 3.246 0 0 0 0-6.492zM5.754 8a2.246 2.246 0 1 1 4.492 0 2.246 2.246 0 0 1-4.492 0z"></path>
#> <path d="M9.796 1.343c-.527-1.79-3.065-1.79-3.592 0l-.094.319a.873.873 0 0 1-1.255.52l-.292-.16c-1.64-.892-3.433.902-2.54 2.541l.159.292a.873.873 0 0 1-.52 1.255l-.319.094c-1.79.527-1.79 3.065 0 3.592l.319.094a.873.873 0 0 1 .52 1.255l-.16.292c-.892 1.64.901 3.434 2.541 2.54l.292-.159a.873.873 0 0 1 1.255.52l.094.319c.527 1.79 3.065 1.79 3.592 0l.094-.319a.873.873 0 0 1 1.255-.52l.292.16c1.64.893 3.434-.902 2.54-2.541l-.159-.292a.873.873 0 0 1 .52-1.255l.319-.094c1.79-.527 1.79-3.065 0-3.592l-.319-.094a.873.873 0 0 1-.52-1.255l.16-.292c.893-1.64-.902-3.433-2.541-2.54l-.292.159a.873.873 0 0 1-1.255-.52l-.094-.319zm-2.633.283c.246-.835 1.428-.835 1.674 0l.094.319a1.873 1.873 0 0 0 2.693 1.115l.291-.16c.764-.415 1.6.42 1.184 1.185l-.159.292a1.873 1.873 0 0 0 1.116 2.692l.318.094c.835.246.835 1.428 0 1.674l-.319.094a1.873 1.873 0 0 0-1.115 2.693l.16.291c.415.764-.42 1.6-1.185 1.184l-.291-.159a1.873 1.873 0 0 0-2.693 1.116l-.094.318c-.246.835-1.428.835-1.674 0l-.094-.319a1.873 1.873 0 0 0-2.692-1.115l-.292.16c-.764.415-1.6-.42-1.184-1.185l.159-.291A1.873 1.873 0 0 0 1.945 8.93l-.319-.094c-.835-.246-.835-1.428 0-1.674l.319-.094A1.873 1.873 0 0 0 3.06 4.377l-.16-.292c-.415-.764.42-1.6 1.185-1.184l.292.159a1.873 1.873 0 0 0 2.692-1.115l.094-.319z"></path></svg></button>
#>       <ul class="dropdown-menu">
#>         <li class="mic-header">
#>           <h6 class="dropdown-header">Microphone</h6>
#>         </li>
#>       </ul>
#>     </div>
#>   </av-settings-menu>
#>   <div class="d-flex flex-column align-items-center" slot="recording-controls" aria-label="Recording controls">
#>     <div class="btn-group m-3">
#>       <button type="button" class="record-button btn-sm btn-secondary rounded-circle p-0 mx-2" aria-label="Record" style="width: 2.5rem; height: 2.5rem; display: flex; justify-content: center; align-items: center;">
#>         <div style="background-color: red; width: 1.5rem; height: 1.5rem; border-radius: 50%; position: absolute; top: 50%; left: 50%; transform: translate(-50%, -50%);"></div>
#>       </button>
#>       <button type="button" class="stop-button btn-sm btn-secondary rounded-circle p-0 mx-2" aria-label="Stop" style="width: 3rem; height: 3rem; display: flex; justify-content: center; align-items: center;">
#>         <div style="background-color: currentColor; width: 1.5rem; height: 1.5rem; border-radius: 0.2rem; position: absolute; top: 50%; left: 50%; transform: translate(-50%, -50%);"></div>
#>       </button>
#>     </div>
#>     <div class="d-flex justify-content-between w-100">
#>       <div class="text-center mx-2">Record</div>
#>       <div class="text-center mx-2">Stop</div>
#>     </div>
#>   </div>
#> </audio-clipper>
input_audio_clip("voice_clip", compact = TRUE)
#> <audio-clipper id="voice_clip" class="shiny-audio-clip" data-compact="true" data-reset-on-record="true">
#>   <av-settings-menu slot="settings" style="display: none;">
#>     <div class="btn-group">
#>       <ul class="dropdown-menu">
#>         <li class="mic-header">
#>           <h6 class="dropdown-header">Microphone</h6>
#>         </li>
#>       </ul>
#>     </div>
#>   </av-settings-menu>
#>   <div class="gptstudio-voice-inline" slot="recording-controls" aria-label="Voice input controls">
#>     <button type="button" class="record-button gptstudio-voice-mic-btn" aria-label="Record" title="Record"><svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 16 16" class="bi bi-mic " style="height:1em;width:1em;fill:currentColor;vertical-align:-0.125em;" aria-hidden="true" role="img" ><path d="M3.5 6.5A.5.5 0 0 1 4 7v1a4 4 0 0 0 8 0V7a.5.5 0 0 1 1 0v1a5 5 0 0 1-4.5 4.975V15h3a.5.5 0 0 1 0 1h-7a.5.5 0 0 1 0-1h3v-2.025A5 5 0 0 1 3 8V7a.5.5 0 0 1 .5-.5z"></path>
#> <path d="M10 8a2 2 0 1 1-4 0V3a2 2 0 1 1 4 0v5zM8 0a3 3 0 0 0-3 3v5a3 3 0 0 0 6 0V3a3 3 0 0 0-3-3z"></path></svg></button>
#>     <div class="voice-recording-bar" style="display: none;">
#>       <span class="gptstudio-voice-dot" aria-hidden="true"></span>
#>       <span class="voice-timer">0:00</span>
#>       <button type="button" class="cancel-button gptstudio-voice-cancel-btn" aria-label="Cancel recording" title="Cancel recording"><svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 16 16" class="bi bi-x-lg " style="height:0.75em;width:0.75em;fill:currentColor;vertical-align:-0.125em;" aria-hidden="true" role="img" ><path d="M2.146 2.854a.5.5 0 1 1 .708-.708L8 7.293l5.146-5.147a.5.5 0 0 1 .708.708L8.707 8l5.147 5.146a.5.5 0 0 1-.708.708L8 8.707l-5.146 5.147a.5.5 0 0 1-.708-.708L7.293 8 2.146 2.854Z"></path></svg></button>
#>       <button type="button" class="stop-button gptstudio-voice-stop-btn" aria-label="Stop" title="Stop"><svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 16 16" class="bi bi-stop-fill " style="height:0.85em;width:0.85em;fill:currentColor;vertical-align:-0.125em;" aria-hidden="true" role="img" ><path d="M5 3.5h6A1.5 1.5 0 0 1 12.5 5v6a1.5 1.5 0 0 1-1.5 1.5H5A1.5 1.5 0 0 1 3.5 11V5A1.5 1.5 0 0 1 5 3.5z"></path></svg></button>
#>     </div>
#>     <div class="voice-transcribing-bar" style="display: none;" role="status" aria-live="polite">
#>       <span class="spinner-border spinner-border-sm" style="width: 0.75rem; height: 0.75rem;" aria-hidden="true"></span>
#>       <span class="voice-transcribing-label">Transcribing...</span>
#>     </div>
#>   </div>
#> </audio-clipper>
```
