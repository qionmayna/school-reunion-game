# Campus bounds and the neighborhood (place v52)

## Players stay inside the school
- `workspace.School.CampusBounds`: 4 invisible walls, 300 studs tall, just outside the fence on every side. The front one also closes the open front gate, so players can look out but can't walk onto the road. Nobody can jump over, even from a roof.
- `ServerScriptService.CampusBoundsServer`: a safety net. Every second it checks every player. Anyone outside the fence (x -168..168, z -220..144) or under the map (y < -30) goes back to the lobby spawn.
- The old 16-stud walls in `PerimeterWall.Barrier` are still there.

## The neighborhood outside (`workspace.Neighborhood`)
- It is scenery only: about 3,150 simple parts, all anchored, with no collisions, no touch and no clicks.
- **Front, across the road:** sari-sari stores, a carinderia, a bakery, a barbershop, a water refilling station, a vulcanizing shop, the barangay hall and a chapel, with rows of houses behind them.
- **Sides and back:** side roads, a back road, and 3 rows of houses on each side (the furthest row is simple boxes). There's a basketball court behind the school.
- **Street details:** electric posts with wires, palms along the fence, parked jeepneys and tricycles. The front road now goes on past the school.
- **Hills** far away. They are set to Persistent, so they always show even with streaming on.
- To rebuild or remove it, run `require(game.ServerStorage.MapTools.Neighborhood).run()` or `.undo()` in the command bar. It uses a fixed random seed, so it comes out the same every time.