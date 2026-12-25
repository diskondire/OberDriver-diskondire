"""Passenger eligibility overlay. Preserve the source catalogue and all SDK records."""
from hashlib import sha256

# Private NPC-Wardrobe evidence S45. One specific model/outfit lost a component
# in 12/12 retained readbacks. Keep catalogue IDs out of the public repository.
S45_PAIR = "00ac277ccb151b160447e93ee04ee6a876714ce860356f64445b8671a8904244"


def incompatible(model, outfit):
    identity = f"{model}/{outfit}".encode("ascii")
    return sha256(identity).hexdigest() == S45_PAIR
