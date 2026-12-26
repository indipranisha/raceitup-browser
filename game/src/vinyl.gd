extends RefCounted

# Keys are the original profile values. Both the picker and the car use
# these silhouettes, independent of installed fonts and emoji support.
const SHAPES = {
	"★": "M32 3L41 22 62 25 47 40 50 61 32 51 14 61 17 40 2 25 23 22Z",
	"♥": "M32 58C27 53 3 37 3 22C3 5 24 1 32 16C40 1 61 5 61 22C61 37 37 53 32 58Z",
	"✿": "M22 16C22 -2 42 -2 42 16C59 7 68 26 51 32C68 40 58 57 42 48C42 66 22 66 22 48C6 57 -4 40 13 32C-4 26 5 7 22 16ZM25 32A7 7 0 1 0 39 32A7 7 0 1 0 25 32Z",
	"☀": "M32 1L39 12 54 10 52 25 63 32 52 39 54 54 39 52 32 63 25 52 10 54 12 39 1 32 12 25 10 10 25 12ZM15 32A17 17 0 1 0 49 32A17 17 0 1 0 15 32ZM20 32A12 12 0 1 0 44 32A12 12 0 1 0 20 32Z",
	"⚡": "M30 3H52L35 25H55L15 62 26 36H9Z",
	"☁": "M15 52C-2 52 -3 28 13 26C14 6 44 4 48 24C66 24 68 52 49 52Z",
	"☂": "M29 10V4H35V10Q58 12 62 35Q53 29 44 35Q40 31 35 32V49C35 66 13 66 13 49H20C20 57 29 57 29 49V32Q24 31 20 35Q11 29 2 35Q6 12 29 10Z",
	"☻": "M4 32A28 28 0 1 0 60 32A28 28 0 1 0 4 32ZM18 25A4 5 0 1 0 26 25A4 5 0 1 0 18 25ZM38 25A4 5 0 1 0 46 25A4 5 0 1 0 38 25ZM14 37Q32 52 50 37Q32 66 14 37Z",
	"♪": "M28 5H36C37 16 58 14 50 34Q48 25 36 24V46C36 63 10 65 10 51C10 42 20 39 28 40Z",
	"✈": "M27 11Q32 -3 37 11L38 24 61 39V46L38 39 36 51 44 57V62L32 59 20 62V57L28 51 26 39 3 46V39L26 24Z",
	"♦": "M32 2L54 32 32 62 10 32Z",
	"♣": "M25 28C8 -5 56 -5 39 28C69 12 67 64 37 44L43 60H21L27 44C-3 64 -5 12 25 28Z",
	"▲": "M32 6L62 57H2Z",
	"●": "M6 32A26 26 0 1 0 58 32A26 26 0 1 0 6 32Z",
	"◆": "M32 3L61 32 32 61 3 32Z",
	"✦": "M32 1Q35 29 63 32Q35 35 32 63Q29 35 1 32Q29 29 32 1Z",
	"✪": "M3 32A29 29 0 1 0 61 32A29 29 0 1 0 3 32ZM32 10L39 25 55 27 43 38 46 54 32 46 18 54 21 38 9 27 25 25Z",
	"✸": "M32 1L39 15 54 10 49 25 63 32 49 39 54 54 39 49 32 63 25 49 10 54 15 39 1 32 15 25 10 10 25 15Z",
	"⚑": "M8 5H15V10C32 0 40 19 58 8V38C40 49 32 30 15 40V60H8Z",
	"✚": "M22 5H42V22H59V42H42V59H22V42H5V22H22Z",
}
const NUMBERS = ["01","02","03","04","05","06","07","08","09","10","11","12"]
static var textures = {}

static func icon(symbol):
	if not textures.has(symbol):
		var image = Image.new()
		var svg = '<svg xmlns="http://www.w3.org/2000/svg" width="256" height="256" viewBox="0 0 64 64"><path fill="white" fill-rule="evenodd" d="%s"/></svg>'
		if image.load_svg_from_string(svg % SHAPES[symbol]) != OK:
			push_error("Invalid sticker shape: "+symbol)
			return null
		image.generate_mipmaps()
		textures[symbol] = ImageTexture.create_from_image(image)
	return textures[symbol]
