# 07 – Remove the channel panel and the day/night theme
blocked_by: [02, 03]
mode: AFK
stories: []
acceptance:
  - test: `cd mac && swift test` passes
  - check: ChannelView.swift and ThemeSchedule.swift are gone, with their tests
  - check: the popover menu has no ZIP code items
  - check: the app builds and nothing references ChannelCard or ThemeSchedule
notes: Theme.swift keeps only what remaining views use.
