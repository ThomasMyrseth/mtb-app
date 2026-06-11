# Singletrack MTB Instagram Bot

Automated MTB reel reposting for the Singletrack MTB Instagram page.

## What it does

1. Scrapes MTB reels from top creators via **Apify**
2. Downloads MP4 files locally (archive)
3. Uploads videos to **Supabase Storage** (`instagram-repost` bucket) for a stable public CDN URL
4. Generates captions with creator credit + app CTA via **OpenAI**
5. Publishes **exactly 2 reels/day** at 10:00 and 18:00 UTC via the **Instagram Graph API**
6. Refills the queue automatically when unpublished posts fall below a threshold

## Prerequisites

- Python 3.11+
- Apify account with API token ([apify.com](https://apify.com))
- OpenAI API key
- Instagram Professional account with Graph API access (long-lived access token)
- Supabase project (same project as `server/`) with an `instagram-repost` bucket set to **public**

## Setup

```bash
cd instagramscraper
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
cp .env.example .env
# Edit .env — copy SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY from server/.env
```

## Supabase Storage Setup

1. Go to your Supabase project → Storage → Buckets
2. Create bucket named `instagram-repost`
3. Set it to **public** (allow public read access)

## Configuration

| Variable | Description | Default |
|---|---|---|
| `APIFY_API_TOKEN` | Apify account token | required |
| `OPENAI_API_KEY` | OpenAI API key | required |
| `INSTAGRAM_USER_ID` | Instagram Business User ID | required |
| `INSTAGRAM_ACCESS_TOKEN` | Long-lived Instagram User Access Token | required |
| `SUPABASE_URL` | Supabase project URL (copy from `server/.env`) | required |
| `SUPABASE_SERVICE_ROLE_KEY` | Supabase service role key (copy from `server/.env`) | required |
| `SUPABASE_REPOST_BUCKET` | Storage bucket name | `instagram-repost` |
| `DB_PATH` | SQLite database file | `singletrack_bot.db` |
| `DOWNLOADS_DIR` | Local video archive directory | `downloads` |
| `CREATORS_CSV` | Path to creators CSV file | `creators.csv` |
| `QUEUE_REFILL_THRESHOLD` | Refill when unpublished count < this | `6` |
| `REELS_PER_CREATOR` | Max reels to scrape per creator | `10` |

## Adding Creators

Edit `creators.csv`:

```csv
username
redbullbike
mattjonesmtb
bernard_kerr
```

## Run

```bash
source .venv/bin/activate
python main.py
```

On startup the bot immediately checks and refills the queue, then enters the scheduler loop.

## Tests

```bash
pytest tests/ -v
```

## Reel Status Lifecycle

```
scraped → downloaded → [uploaded to Supabase] → captioned → published
                                                          ↘ failed
```

## Scheduler

| Job | Schedule | Description |
|---|---|---|
| `publish_morning` | 10:00 UTC daily | Publish next queued reel |
| `publish_evening` | 18:00 UTC daily | Publish next queued reel |
| `refill_queue` | Every 4h at :05 | Scrape if queue < threshold |

## Inspect the database

```bash
sqlite3 singletrack_bot.db "SELECT shortcode, status, creator_username FROM reels ORDER BY created_at DESC LIMIT 10;"
```
