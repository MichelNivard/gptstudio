# Local Models with Ollama

[Ollama](https://ollama.com/) lets you run open-weights language models
locally on your own machine with no API keys required. `gptstudio`
detects a running Ollama server automatically via
[ellmer](https://ellmer.tidyverse.org) and lists every model you have
pulled.

## Installing Ollama & Pulling a Model

1.  Install Ollama for macOS, Linux, or Windows from
    [ollama.com](https://ollama.com/).
2.  Pull a model from the [Ollama model
    library](https://ollama.com/library), for example:

``` bash
ollama pull llama3.2
# Or a coding-focused model:
ollama pull qwen2.5-coder
```

3.  Verify that `gptstudio` sees your local Ollama instance:

``` r

gptstudio::gptstudio_sitrep()
```

4.  Launch
    [`gptstudio::gptstudio_chat()`](../../reference/gptstudio_chat.md),
    click the model pill in the footer, and select **Ollama** under
    **Configured** providers.

## Customizing the Ollama Host

By default, `gptstudio` connects to `http://localhost:11434`. If Ollama
runs on a different port or remote host, set `OLLAMA_HOST` in your
`.Renviron` file:

``` r

usethis::edit_r_environ()
```

``` bash
OLLAMA_HOST="http://localhost:11434"
```

Save `.Renviron` and restart your R session for the change to take
effect.

## Running Ollama in Docker (Optional)

If you prefer Docker over the native installer, you can run Ollama in a
container:

``` bash
docker run -d -v ollama:/root/.ollama -p 11434:11434 --name ollama ollama/ollama
docker exec -it ollama ollama pull llama3.2
```

See the [Docker installation guide](https://docs.docker.com/get-docker/)
for platform-specific setup details.
