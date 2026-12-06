# Azure OpenAI API Service

## Configuring Azure OpenAI

`gptstudio` connects to Azure OpenAI through
[`ellmer::chat_azure_openai()`](https://ellmer.tidyverse.org/reference/chat_azure_openai.html).
To configure it, add your Azure OpenAI endpoint, deployment name, and
credentials to `.Renviron`:

``` r

usethis::edit_r_environ()
```

``` bash
AZURE_OPENAI_ENDPOINT="https://your-resource.openai.azure.com"
AZURE_OPENAI_DEPLOYMENT_NAME="your-deployment-name"
AZURE_OPENAI_API_KEY="your-api-key"
# Optional: specify an API version if required by your deployment
AZURE_OPENAI_API_VERSION="2024-10-21"
```

If your organization authenticates with Microsoft Entra ID (Azure AD) or
managed identity instead of a static API key,
[ellmer](https://ellmer.tidyverse.org) can automatically use your Azure
credentials when `AZURE_OPENAI_ENDPOINT` and
`AZURE_OPENAI_DEPLOYMENT_NAME` are set.

Save `.Renviron`, restart your R session, and confirm your setup with:

``` r

gptstudio::gptstudio_sitrep()
```

**Caution:** Never commit `.Renviron` or API keys to version control.
