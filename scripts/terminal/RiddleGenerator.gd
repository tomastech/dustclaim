class_name RiddleGenerator
extends RefCounted


static func generate(seed_value: int) -> Dictionary:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	var archive: String = "198.51.100.%d" % rng.randi_range(10, 249)
	var channel: int = rng.randi_range(10, 239)
	var drift: int = rng.randi_range(3, 12)
	var tape: String = Marshalls.raw_to_base64(archive.to_utf8_buffer())
	return {
		"archive": archive,
		"vault": "203.0.113.%d" % channel,
		"side_a": "\n".join([
			"Ghost Trail   /   Tape A",
			"The last shift at Sundial recorded one pulse after the mine went dark.",
			"Read the return address with this command, keeping the letter case.",
			"base64 " + tape,
			"Use decode <ip> here, then download cracker_v2.bin for the archive."
		]),
		"side_b": "\n".join([
			"Ghost Trail   /   Tape B",
			"That pulse came from a crane still circling the buried vault.",
			"Rebuild its address  203.0.113.X",
			"X is the carrier (%d kHz) minus the drift (%d kHz)." % [channel + drift, drift],
			"Use decode <ip> here, then download cracker_v3.bin for the vault."
		])
	}
