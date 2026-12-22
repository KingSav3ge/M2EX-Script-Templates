# Accept and decline buttons on event cards

`Campaign.raiseEvent(picture, title, body, true, ...)` asks the player a question. The buttons only appear when the
mod's `data/descr_event_images.txt` has a place for them. The file that comes with Medieval II has none, so the card
shows only a tick, and pressing it counts as neither answer. The Kingdoms campaigns have the buttons.

| Your mod has | What to do |
| --- | --- |
| a `descr_event_images.txt` taken from Kingdoms | nothing |
| one taken from Medieval II, or none at all | change the `historic_event` entry as below |

If your mod has no such file, copy the one from the game's `data` folder into your mod's `data` folder first. Then make
the `historic_event` entry read:

```
historic_event
	icon	historic
	importance high
	heading_items	3
	footer_items	1
	format
	{
		string	center verdana black
		image	center
		spacer	8
		multistring	left verdana_sml khaki left
		condition
		{
			true
			{
				group center 8
				{
					accept    right
					decline   left
				}
			}
			false
			{
				group center 8
				{
					spacer 1
				}
			}
		}
	}
```

`true` is the card that asks something, `false` every other card. Leave `historic_event_movie` as it is.

Scripts here that ask questions this way go through the event engine. Without the buttons it takes the default answer
when the turn ends, which for most cards is to decline.
