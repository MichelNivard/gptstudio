# List supported service providers

List the names of all AI service providers supported by `gptstudio` via
`{ellmer}`.

## Usage

``` r
get_all_available_services()
```

## Value

A character vector of supported service names.

## Examples

``` r
get_all_available_services()
#>  [1] "openai"            "anthropic"         "google_gemini"    
#>  [4] "azure_openai"      "ollama"            "aws_bedrock"      
#>  [7] "databricks"        "github"            "groq"             
#> [10] "huggingface"       "lmstudio"          "mistral"          
#> [13] "openrouter"        "perplexity"        "snowflake"        
#> [16] "cohere"            "openai_compatible"
```
