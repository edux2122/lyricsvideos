# Stock search providers

Templates can use a background the user searches for. The app talks only to official APIs. It does not scrape Google or other sites.

Keys are empty by default. Enter your own free keys in **Provider settings**. They are stored in the local app support file `lyricsvideos_settings.json`. Do not commit that file. `config.example.json` shows the empty shape.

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

## What was verified here

This repository does not include provider keys. Without a user-supplied free key, search returns a clear empty-key error. Live Pexels, Pixabay, and Google searches were not run in this environment.
