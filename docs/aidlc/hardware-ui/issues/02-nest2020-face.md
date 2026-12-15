# 02 – Nest Thermostat (2020) face replaces the channel panel
blocked_by: [01]
mode: HITL
stories: [1, 2, 5]
acceptance:
  - test: `cd mac && swift test` passes
  - check: the popover shows the 2020 face, drawn by Hearth, no Google marks or fonts, with room temperature and setpoint
  - check: scroll, drag on the ring and arrow keys change the setpoint through ThermostatStore
  - check: ring color follows FaceModel for each mode
  - check: thermostat name menu above the face switches thermostats
notes: new face view reading FaceModel; PopoverView swaps ChannelCard for it. ChannelView stays until 07. UI judgment, so HITL.
