extends RefCounted
## Reference text for the actual shared lane game and original venue modes.
const PAGES = [
	[
		["Your goal", "Keep four counters moving. Select a lane, serve a full glass to an approaching customer, then catch the empty glass they slide back. Push all customers out of the entrance and wait for the last glass to clear the counter."],
		["Touch controls", "Tap a counter or the up/down arrows to select it. Up and down wrap around all four lanes and return you to the tap. Hold the left arrow to walk toward the entrance; hold right to return to the tap. Use your other thumb for SERVE. Catch an empty just by standing in its path."],
		["Keyboard", "Arrow keys or WASD move; 1–4 select counters directly. Space or Enter serves (hold and release when using Hold to Fill). Escape pauses or closes the current menu."],
		["Serving styles", "Instant Serve sends one full drink per tap. Hold to Fill requires a complete fill before release; the fill meter shows progress. Stop walking and stand at the tap to pour. Releasing early cancels an unfinished drink. Modern Instant Serve returns to the tap automatically; OG does so only on Relaxed or Easy."],
		["Customers and returns", "A hit pushes a customer back. If pushed out of the entrance, the customer is cleared. Otherwise they drink, return the empty, and approach again. Prioritize the customer closest to the tap and any glass about to fall. Do not send extra drinks blindly."],
		["Lives and scoring", "Start with 4 lives, except Practice. Lose a life if a customer reaches your tap, a full drink falls off the far end, or a returning glass breaks at your end. Continue until all lives are gone. Serving and catching build a streak; clearing customers, collecting tips and finishing stages earn points. A tip is worth 240 and slows the crowd for 2.4 seconds. Extra life at 12,000 points and every 24,000 points thereafter, up to 6 lives."],
		["Sound, display and exit", "Use MUTE on the HUD or Audio & Graphics for separate music, effects and ambience levels. Pause with II or Android Back. In the pause menu, Help and Info do not advance the game. On the main menu, press Android Back twice within 3 seconds to close the app. Portrait and landscape are supported."]
	],
	[
		["Level Rush", "Start in the Wild West Saloon with a gentle opening. Play three rounds at each venue, then the alternating Five-Cup Shell Game or Tip Express challenge. Score and lives carry forward. After 24 levels (eight venues), the circuit repeats at higher difficulty."],
		["Endless Rush", "Start in the first venue with a more demanding pace. Three-round venues and alternating bonus games repeat until your lives run out."],
		["Practice", "Choose any of the eight venues. Practice has unlimited lives, slower arrivals and returns, and stays at the selected venue as waves advance. Use it to learn the controls and catching rhythm."],
		["Five-Cup Shell Game", "Watch the bartender hide a gold token under one of five red cups, then track it through the shuffle. Tap the cup you believe hides the token (or press 1–5). A correct choice earns 1,000 points. A miss costs no life. This alternates with Tip Express between venues."],
		["Tip Express cup challenge", "Catch six sliding glasses. Each catch earns 180 points, with 480 extra for catching all six. Missed bonus cups never cost a life."],
		["Read the 3D counters", "The amber/orange full drink slides toward the customers. Cyan or blue hollow glasses are returning empties. Walk to bright green cash tips to collect them before they disappear. Customers stand on the far side of the counter; you move on the near side."],
		["Change serving style", "Instant Serve is the default. Pause and choose SERVING to toggle between Instant Serve and Hold to Fill. Instant Serve automatically takes you back to the tap when you press SERVE. Do not serve into an empty lane."],
		["The eight venues", "1. Wild West Saloon — honky-tonk\n2. Irish Pub — Celtic rock\n3. 1950s Diner — rockabilly\n4. Beach Tiki Bar — surf rock\n5. Biker Bar — hard rock\n6. Neon Nightclub — EDM\n7. Space Cantina — synthwave\n8. Oktoberfest — Bavarian party music"]
	],
	[
		["OG Arcade", "Play the original retro-style four-counter mode with pixel-art rooms, four starting lives, and a separate best score. Choose OG Arcade from the main menu to configure your run."],
		["Difficulty and filling", "Relaxed, Easy, Normal, Hard and Expert change customer, spawn and return timing. Hold to Fill requires holding SERVE until full, then releasing. Instant Serve sends a mug immediately; Relaxed and Easy automatically move you back to the tap. On Normal and above, return to the tap first. Change these options before starting or while paused."],
		["13-stage circuit", "Coyote Junction: stages 1–3. Halftime Social: stages 4–6. Amp Yard: stages 7–9. Lunar Depot: stages 10–13. After stage 13 the circuit starts over at a higher difficulty. Clear every approaching customer and catch the remaining empties to advance."],
		["Five-Cup Shell Game", "Watch the gold token and follow its cup as the bartender slides five red cups around. Tap a cup or press 1–5 after shuffling. A correct choice earns 1,000 points; a miss costs no life. The shell game and Tip Express alternate between rooms."],
		["Tip Express bonus", "Between rooms, Tip Express alternates with the Five-Cup Shell Game. Catch six incoming glasses. Select the correct row and stand in the path of each glass. Each catch is worth 180 points; catching all six earns 480 extra. Missing a bonus glass does not cost a life."],
		["Tips and strategy", "Walk along the counter to pick up tips and catch glasses early, but return to the tap before pouring. Collecting a tip briefly slows guests. Lane switching always resets you to the tap; use that to prioritize the closest customers and glasses. Follow the shared controls and life rules on the Controls tab."]
	]
]
