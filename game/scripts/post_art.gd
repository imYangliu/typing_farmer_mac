extends RefCounted
## 每条邮路都从第一封延续到第六封。图与文字按印刷顺序一一对应。
const SHEETS = [
	preload("res://assets/storybook/post-spring.jpg"), preload("res://assets/storybook/post-summer.jpg"),
	preload("res://assets/storybook/post-autumn.jpg"), preload("res://assets/storybook/post-winter.jpg")]
const GUESTS = preload("res://assets/storybook/post-guests.png")
const GREETINGS = [
	"上次那棵树长高了。等它结了果子，我们再去野餐吧！",
	"今天水车旁边有好多萤火虫。等天一黑，我就带你去看。",
	"我学会做派了。这次我会给你留一大块，真的！",
	"红手套的主人寄来了毛线。等下雪了，我给阿麦也织条围巾。"]
const THANKS = [
	"啾！真香。我偷偷带了一粒种子来，种在上次的爪印旁边了。",
	"吃饱啦！我捡了片最圆的荷叶，留给你装月光。",
	"要是我藏的果子找不到了，就来你这里吃晚饭吧。",
	"谢谢你！回去的脚印会有点深，因为我吃得圆滚滚的。"]
const YARD = preload("res://assets/storybook/post-souvenirs.png")
const COLORS = [Color("f3b0bd"), Color("ffdf70"), Color("df8131"), Color("e2f9ff")]
const STORIES = [
	["没有地址的信", "红信箱里有封粉色的信，只写了「给春天」。我闻了闻，信角有一点湿泥巴的味道。"],
	["跟上那阵风", "一阵风把信吹跑了！我追着花瓣翻过山坡，瞧见溪水里有个粉红的小尖角。"],
	["纸船靠岸", "是那封信。有人把它折成了一条小船。船舱里躺着一粒种子，圆滚滚的，像颗小鼻子。"],
	["一人一把伞", "小黄鸡说船是它放的。它想给光秃秃的山坡寄一棵树。雨下大了，我们各捡了一片叶子。"],
	["爪印旁的新芽", "种子发芽了。我用前爪刨了个坑，小黄鸡把土踩平。要是明年路过，认准旁边的爪印。"],
	["春天收到了", "今天在小树上系了条红丝带。小黄鸡多铺了一块餐巾，特意把面朝晚霞的位置留给你。"],
	["借一盏灯", "水獭要办灯会，托我找一盏能漂起来的灯。我提着这盏走了半天，光把向日葵照醒了。"],
	["桥下的木筏", "水獭让我上筏。我们把灯搁在水面，它咕咚一声就沉了。还好有条鱼在底下接住。"],
	["银色的回答", "小银鱼把灯顶上岸，尾巴在水面拍了两下。它要我去看看荷叶，雨点也能在上面打滚。"],
	["一叶小船", "我坐在船里，把荷叶折成小碗。放一颗露珠进去，月亮在里面晃呀晃。我们还差一点光。"],
	["水车边的星星", "水车停下时，草丛里亮起一片萤火。我没带走它们，只请它们沿着河岸给小船引路。"],
	["河流亮了", "水獭用薄纸折了满满一筏小灯。第一盏划过水面时，岸上的萤火一只接一只地亮了。"],
	["一顶枫叶帽", "诺拉给我画了去枫糖镇的路。刚过石墙，一片枫叶落在我头上。好啦，参加秋宴的帽子有了。"],
	["松鼠的那一份", "松鼠摇下一篮苹果，自己只留了一颗。它说想请全镇吃一个派，可烤箱离这里好远。"],
	["搭南瓜车", "我跟苹果一起挤上南瓜车。车轮每颠一下，就有一颗苹果滚进我怀里。我数到十二颗睡着了。"],
	["一勺琥珀", "诺拉在面团里加了枫糖浆。松鼠在窗外着急得直跺脚，它以为我们把整个秋天倒进去了。"],
	["守住香气", "派在窗边放凉，我负责看守。光是肉桂的香味就引来了半条街的人，我的尾巴快摇酸了。"],
	["最长的一桌", "我们把小桌子拼到街角。松鼠拿出最后一颗苹果，切成薄薄的月牙，给每一份派都戴上了帽子。"],
	["雪地第一行", "第一场雪把路藏起来了。我往前蹦了三步，回头一看，雪地上多出了一串会拐弯的邮戳。"],
	["一只红手套", "冰湖边只有一只手套。里面还暖着，指尖沾了一点松针。我把它装进邮包最干燥的那一层。"],
	["蓝围巾向导", "白兔认得这个针脚。它领我过木桥，每走几步就回头看看，怕我又一头扎进雪堆。"],
	["敲门三下", "木屋的门把手太高，我用尾巴敲了三下。屋里传来脚步声，还有一只手套在窗边晃。"],
	["壁炉前的空位", "两只手套又挨着了。白兔把最暖的那块地毯分给我一半。快睡着时，窗外忽然变绿了。"],
	["写在天上的回信", "山谷上方飘着一条发光的长围巾。我把邮包翻了个遍，装不下这片天，就把它画下来寄给你。"]
]

static func postcard(id: int) -> AtlasTexture:
	var part := AtlasTexture.new()
	part.atlas = SHEETS[id / 6]
	# 1024 不能三等分，按行界分别取整，留 4 像素避开印刷接缝。
	var top := roundi((id / 2 % 3) * 1024.0 / 3)
	part.region = Rect2((id % 2) * 512 + 4, top + 4, 504, 333)
	part.filter_clip = true
	return part

static func gift_region(id: int) -> Rect2:
	return Rect2(Vector2(id%3, id/3)*288, Vector2.ONE*288)

static func gift(id: int) -> AtlasTexture:
	var image := AtlasTexture.new()
	image.atlas = YARD
	image.region = gift_region(id)
	image.filter_clip = true
	return image

static func friend_picture(guest: int, pose: int) -> AtlasTexture:
	var image := AtlasTexture.new()
	image.atlas = GUESTS
	image.region = gift_region(3*guest+pose)
	image.filter_clip = true
	return image

static func friend_pose(age: float) -> int:
	# 先低头吃一口，停顿一下再举起双手。
	if age < 0 or age >= 1.64: return 0
	if age < .61: return 1
	return 0 if age < .72 else 2
