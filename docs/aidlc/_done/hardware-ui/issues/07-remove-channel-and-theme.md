# 07 – Remove the channel panel, the day/night theme and the Fan row
blocked_by: [02, 03]
mode: AFK
stories: []
acceptance:
  - test: `cd mac && swift test` passes
  - check: ChannelView.swift and ThemeSchedule.swift are gone, with their tests
  - check: the popover menu has no ZIP code items
  - check: the Fan row under the face is gone; the face menu is the only fan control
  - check: the app builds and nothing references ChannelCard or ThemeSchedule
notes: move onWheelScroll out of ChannelView.swift first (Nest2020Face uses it). Theme.swift keeps only what remaining views use.
