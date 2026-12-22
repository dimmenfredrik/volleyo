extends RefCounted
## How each ground of run/venues.gd looks. stadium.gd builds it with the oddball pen.
## floor: the pattern in ground.gdshader. stars: how many show. air: cloud shadows and wind.
## things: [drawing, x, z, height, kind], kinds as in stadium.gd. scatter: small things everywhere.
const FLOOR := [&"", &"dunes", &"lava", &"city", &"moon", &"ice", &"bog"]
const TABLE := {
	&"dunes": {"stars": 0.0, "air": 1.0, "scatter": "dry", "haze": "f6c98c",
		"paint": {"ink": "2a1530", "grass_a": "d9a25c", "grass_b": "e3b06a", "apron": "c98a4c", "outer": "cf8f4c", "chalk": "fff6e0", "sky_a": "f7b267", "sky_b": "f9c784", "sky_c": "fde2ae"},
		"things": [["dune", -26, -49, 5.6], ["dune", 6, -51, 6.8], ["dune", 30, -48.5, 5.6], ["pyramid", -13, -48.5, 6.6], ["pyramid", 19, -49, 5], ["dune", -40, -20, 6], ["dune", 41, 2, 6],
			["cactus0", -36, -37, 7.5, 3], ["cactus1", 35.5, -38, 7, 3], ["cactus1", -37.5, -4, 6.5, 3], ["cactus0", 37.5, -14, 7.5, 3], ["cactus0", -37, 22, 7, 3], ["cactus1", 38, 26, 7, 3], ["cactus0", 36, 41, 7, 3],
			["camel", -34, 8, 5], ["camel", 35, 14, 5], ["bones", 33.5, -26, 3.4], ["bones", -33, -26, 3.6], ["camel", 3, -44.5, 4.4], ["bones", -14, 40.4, 3], ["cactus1", 16, 40.8, 4]]},
	&"lava": {"stars": 0.0, "air": .4, "scatter": "coal", "haze": "8a4a58",
		"paint": {"ink": "150c1e", "grass_a": "51435f", "grass_b": "5b4c69", "apron": "3d3149", "outer": "35293f", "chalk": "ffe9c4", "sky_a": "e2572a", "sky_b": "ff8a2e", "sky_c": "ffd65c"},
		"things": [["volcano", 4, -50, 7.6], ["spire0", -27, -48, 5.9], ["spire1", 30, -47.5, 5.6], ["spire0", -17, -49, 4.6], ["spire1", 21, -49, 4.6], ["smoke", -9, -51, 3, 4], ["smoke", 17, -52.5, 2.6, 4],
			["spire1", -37, -36, 8], ["spire0", 37, -34, 8.5], ["spire0", -38, -12, 8], ["spire1", 38, -9, 8], ["spire1", -38, 14, 8], ["spire0", 38.5, 16, 8], ["spire0", -37, 37, 8], ["spire1", 37, 39, 8],
			["pot", -33.5, -22, 4], ["pot", 34, 4, 4], ["pot", -14, 40.6, 3], ["spire0", 16, 40.8, 4]]},
	&"city": {"stars": .35, "air": .8, "scatter": "", "haze": "d9739a",
		"paint": {"ink": "15122b", "grass_a": "2b5490", "grass_b": "315c9a", "apron": "b9504f", "outer": "6a6585", "chalk": "f8f4e4", "sky_a": "6a4a9a", "sky_b": "b8588f", "sky_c": "f28a70"},
		"things": [["tower0", -31, -50, 8.6], ["tower2", -20.5, -52, 9.9], ["tower3", -10, -50, 6.6], ["billboard", 1.5, -47, 5.3], ["tower1", 12, -51, 8.6], ["tower2", 23, -52, 9.9], ["tower0", 33.5, -49, 8.6],
			["tower1", -25.5, -50.5, 7.5], ["tower3", -15, -51, 7], ["tower2", 7, -51, 9], ["tower3", 17.5, -51, 7.5], ["tower1", 28, -50.5, 8.5], ["tower1", -41, -30, 12], ["tower3", -42, -10, 11], ["tower0", -42, 10, 12], ["tower2", -42, 30, 12], ["tower2", 41, -28, 12], ["tower0", 42, -8, 12], ["tower1", 42, 12, 12], ["tower3", 42, 32, 11],
			["vent", -34, -20, 4], ["vent", 34.5, 6, 4], ["pigeon", -33, 4, 3], ["pigeon", 33.5, -14, 3], ["bin", 34, -31, 3.4], ["bin", -34, 22, 3.4], ["pigeon", 12, -44.4, 2.6], ["bin", -14, 40.4, 3], ["pigeon", 15, 40.4, 2.8]]},
	&"moon": {"stars": 1.0, "air": 0.0, "scatter": "pebble", "haze": "4a4590",
		"paint": {"ink": "120f2a", "grass_a": "8380a6", "grass_b": "8d8ab0", "apron": "6f6b94", "outer": "7672a0", "chalk": "f6f2ff", "sky_a": "17153f", "sky_b": "221e55", "sky_c": "322b72"},
		"things": [["ridge", -22, -49, 5.6], ["ridge", 8, -51, 6.4], ["ridge", 31, -48.5, 5.2], ["earth", -34, -48, 4.6], ["dome", 17, -48.5, 5], ["lander", -8, -47, 4.6],
			["ridge", -41, -18, 5.5], ["ridge", 41.5, 6, 5.5], ["dome", -38.5, 12, 7], ["lander", 37, -24, 7.5], ["dome", 39, 28, 7], ["lander", -37, -34, 7],
			["spacesheep", -33.5, -8, 3.6], ["spacesheep", 34, -6, 3.6], ["spacesheep", 34, 18, 3.4], ["spacesheep", -34, 28, 3.6], ["spacesheep", 3, -44.4, 3], ["spacesheep", -14, 40.4, 3]]},
	&"ice": {"stars": .5, "air": .8, "scatter": "drift", "haze": "7fb6d6",
		"paint": {"ink": "16224a", "grass_a": "b4dcec", "grass_b": "c2e5f1", "apron": "8fc0da", "outer": "dfeef4", "chalk": "c93f4e", "sky_a": "23407c", "sky_b": "2c6a94", "sky_c": "4fc3a1"},
		"things": [["berg0", -26, -49, 7.3], ["berg1", -5, -51, 8.6], ["berg0", 14, -50, 6.6], ["berg1", 31, -48.5, 6.6], ["berg0", -42, -24, 9], ["berg1", 42, -4, 9], ["berg0", 42, 24, 9],
			["snowpine", -36, -38, 7.5, 3], ["snowpine", 36, -36, 7.5, 3], ["snowpine", -38, -6, 7, 3], ["snowpine", 38, -20, 7, 3], ["snowpine", -38, 24, 7.5, 3], ["snowpine", 37, 40, 7, 3],
			["igloo", -36, 8, 5.5], ["igloo", 36.5, 10, 5.5], ["snowman", -33.5, -18, 4.4], ["snowman", 33.5, -28, 4.4], ["penguin", 33.5, 0, 3], ["penguin", 4, -44.4, 2.8], ["penguin", -14, 40.4, 3], ["snowman", 16, 40.8, 3.6]]},
	&"bog": {"stars": .25, "air": .6, "scatter": "reed", "haze": "3f8274",
		"paint": {"ink": "0f1a26", "grass_a": "4a7c3e", "grass_b": "568a46", "apron": "6b5a38", "outer": "2c5b3e", "chalk": "eef0d2", "sky_a": "1d4a52", "sky_b": "2a6462", "sky_c": "4a8f7c"},
		"things": [["mound", -24, -49, 5.6], ["mound", 4, -51, 6.4], ["mound", 30, -48.5, 5.6], ["shroom0", -14, -48.5, 7.3], ["shroom1", 17, -48.5, 6.6], ["hut", 29, -47.5, 5.6], ["shroom2", -31, -47, 5.9],
			["shroom1", -39, -27, 9], ["shroom2", 39, -26, 9.5], ["shroom0", -39.5, 0, 9.5], ["shroom0", 40, 6, 9], ["hut", -39, 24, 8], ["shroom1", 39.5, 32, 9],
			["frog", -33.5, -14, 3], ["frog", 34, -10, 3], ["frog", 33.5, 18, 3.2], ["frog", -34, 12, 2.8], ["frog", 5, -44.4, 2.6], ["frog", -14, 40.4, 2.6], ["shroom2", 16, 41, 3.6]]},
}
