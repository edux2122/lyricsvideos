# Stock search and chat providers

Templates can use a background the user searches for. The app talks only to official APIs. It does not scrape Google or other sites.

Search works in two ways:

- Keyless public search: NASA Image and Video Library, and Wikimedia Commons
- Keyed search: Pexels, Pixabay, and Google Custom Search after you add your own free keys

Results appear in the editor so you can browse and select one. Selection downloads that file and uses it as the lyric-video background.

Keys are empty by default. Enter your own free keys in **Provider settings**. They are stored in the local app support file `lyricsvideos_settings.json`. Do not commit that file. `config.example.json` shows the empty shape.

## NASA Image and Video Library

No key is required. The client calls `https://images-api.nasa.gov/search` and then `https://images-api.nasa.gov/asset/{nasa_id}` when you select a result. Image downloads prefer a JPEG. If NASA only offers a TIFF, FFmpeg converts it so the preview can show it.

See https://images.nasa.gov/docs/images.nasa.gov_api_docs.pdf

NASA media is often free to use, but some items have separate copyright. Review the item before you publish.

## Wikimedia Commons

No key is required. The client calls the official MediaWiki API at `https://commons.wikimedia.org/w/api.php` and sends a descriptive User-Agent.

See https://commons.wikimedia.org/wiki/Commons:API

Each file has its own license. The app stores the file credit. Review the license before you publish.

If Commons search is busy, the app shows that API error and does not invent results.

## Pexels

1. Create a free account at https://www.pexels.com/api/
2. Request an API key
3. Paste it into Provider settings

The client calls `https://api.pexels.com/v1/search` for photos and `https://api.pexels.com/videos/search` for videos, with the key in the `Authorization` header.

Pexels asks that you credit the photographer and Pexels. The app stores that credit on the project.

## Pixabay

1. Create a free account at https://pixabay.com/api/docs/
2. Copy the API key shown for your account
3. Paste it into Provider settings

The client calls `https://pixabay.com/api/` for images and `https://pixabay.com/api/videos/` for videos.

## Google

Google search is available only through the official Custom Search JSON API, and only after you configure both:

- a Google Cloud API key with Custom Search JSON API enabled
- a Programmable Search Engine ID (`cx`)

See https://developers.google.com/custom-search/v1/overview

The client calls `https://www.googleapis.com/customsearch/v1` with `searchType=image`. Video search is not offered through this Google API path. If either value is empty, the app shows an error and does not search.

Google results may point at third-party images. Review the license of any image before you use it in a video.

## Chat model

The look chat uses an OpenAI-compatible `/v1/chat/completions` endpoint that you configure. A free local option is Ollama:

```bash
ollama pull qwen2.5:1.5b
ollama serve
```

Then set Chat base URL to `http://127.0.0.1:11434` and Chat model to `qwen2.5:1.5b`. The API key can stay empty for a local server. A smaller model may reply, but the app applies a plan only when the model returns a known template and a lyric flow of `bottom`, `center`, `top`, or `alternate`.

If the URL or model is empty, the chat shows an error and does not invent a reply.

## What was verified here

NASA keyless search returned live results. Selecting a NASA image downloaded a JPEG, the editor preview showed that photo behind the lyrics, and an export used it as the background. Wikimedia Commons keyless search returned live results earlier and a selected Commons image was downloaded. A later Commons search returned the busy error, and the app showed that error without inventing results. `ollama pull` could not fetch model blobs here, so a public Qwen2.5 1.5B Instruct GGUF was downloaded from Hugging Face and imported into local Ollama. With that model configured and no API key, the look chat returned a plan and the app applied mood, template, lyric flow, and search query. A 0.5B model returned an invalid lyric flow, and that reply was not a usable plan. With no model configured, the chat showed an error and did not invent a reply. Pexels, Pixabay, and Google still need a user-supplied free key.
