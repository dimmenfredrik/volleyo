#!/bin/sh
# Assembles the single self-contained index.html from src/.
cd "$(dirname "$0")"
{
  printf '<!DOCTYPE html>\n<html lang="en">\n<head>\n<meta charset="utf-8">\n<meta name="viewport" content="width=device-width, initial-scale=1">\n<meta name="theme-color" content="#141225">\n<title>Volleyo</title>\n<meta name="claude:search" content="A football draft and season simulation game for a group of friends. Players spin a horizontal club reel, snake-draft Premier League players into a random formation under a 15-second timer, then simulate a 38-week season with injuries, fatigue and manager dilemmas. Pixel-art fantasy football draft game for PC and mobile with relics, a three-reel bench and roguelike event cards.">\n<style>\n'
  cat src/fonts-pp.css src/style.css
  printf '</style>\n</head>\n<body>\n<div id="app"></div>\n<script>\n'
  cat src/data-1.js src/data-2.js src/data-3.js src/data-4.js src/data-cl.js src/data-nat.js src/data-totw.js
  printf '</script>\n<script>\n'
  cat src/app.js
  printf '</script>\n</body>\n</html>\n'
} > index.html
