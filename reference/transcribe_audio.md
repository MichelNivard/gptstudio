# Transcribe Audio from Data URI Using OpenAI's Transcription API

Decodes a base64 audio data URI (such as `audio/webm` recorded by
[`input_audio_clip()`](input_audio_clip.md)) and sends it directly to
the configured OpenAI `/audio/transcriptions` endpoint—no `ffmpeg`
installation is required for standard browser formats (`webm`, `mp4`,
`mp3`, `wav`, `ogg`).

## Usage

``` r
transcribe_audio(
  audio_input,
  api_key = Sys.getenv("OPENAI_API_KEY"),
  model = getOption("gptstudio.transcription_model", "gpt-4o-mini-transcribe"),
  base_url = get_openai_base_url()
)
```

## Arguments

- audio_input:

  A single character string containing the audio data URI.

- api_key:

  Your OpenAI (or OpenAI-compatible) API key. Defaults to
  `Sys.getenv("OPENAI_API_KEY")`.

- model:

  Transcription model ID. Defaults to
  `getOption("gptstudio.transcription_model", "gpt-4o-mini-transcribe")`.

- base_url:

  Base API URL. Defaults to `getOption("gptstudio.openai_url")` or
  `OPENAI_API_URL` (`"https://api.openai.com/v1"`).

## Value

A character string containing the transcribed text (returned invisibly).

## Examples

``` r
if (FALSE) { # \dontrun{
audio_uri <- "data:audio/webm;base64,SGVsbG8gV29ybGQ="
transcription <- transcribe_audio(audio_uri)
} # }
```
