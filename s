name: Sync NOC (iCitePubmed.tsv.gz)

on:
  schedule:
    - cron: '0 0 1 * *'   # 每月 1 号 00:00 UTC
  workflow_dispatch:      # 手动触发按钮（可选）
  push:
    branches: [ main ]    # 每次推 yml 也跑一次，方便调试

jobs:
  sync:
    runs-on: ubuntu-latest
    permissions:
      contents: write     # 允许写 Release
    steps:
      - name: Checkout
        uses: actions/checkout@v4

      - name: Get latest Figshare download URL
        id: fig
        run: |
          # 调用 Figshare API，取合集 4586573 里文件名含 iCitePubmed 的最新条目
          URL=$(curl -s \
            'https://api.figshare.com/v2/collections/4586573/articles' | \
            jq -r '.[] | select(.title | contains("iCitePubmed")) | .files[] | select(.name | endswith(".gz")) | .download_url' | \
            head -n1)
          echo "url=$URL" >> $GITHUB_OUTPUT

      - name: Download file
        run: |
          wget -q --show-progress -O iCitePubmed.tsv.gz ${{ steps.fig.outputs.url }}

      - name: Get current date
        id: date
        run: echo "date=$(date +%Y-%m-%d)" >> $GITHUB_OUTPUT

      - name: Upload/Overwrite Release
        uses: ncipollo/release-action@v1
        with:
          tag: current
          name: "NOC snapshot ${{ steps.date.outputs.date }}"
          body: "Auto-sync from NIH Figshare"
          artifacts: "iCitePubmed.tsv.gz"
          artifactContentType: application/gzip
          allowUpdates: true   # 关键：同名覆盖
          removeArtifacts: true
