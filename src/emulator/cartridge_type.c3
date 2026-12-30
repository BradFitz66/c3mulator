module emulator::cartridge_type;

const char[] SUPPORTED_TYPES = {
	0x13,0x12,0x11,0x0,0x01,0x02,0x03,0x19,0x1A,0x1B
};

enum CartridgeType
{
	NO_MBC,
	MBC1,
	MBC2,
	MBC3,
	MBC5,
	MBC6,
	MBC7,
	MMM01,
	POCKET_CAMERA,
	BANDAI_TAMA5,
	HUC3,
	HUC1,
	UNKNOWN
}


struct CartridgeTypeInfo
{
	CartridgeType type;
	bool has_ram;
	bool has_battery;
	bool has_timer;
	bool has_rumble;
	bool has_accelerometer;
	char* readable_name;
}

fn CartridgeTypeInfo get_cartridge_type_info(char cartridge_type)
{
	return CART_TYPE_DATA[(usz)cartridge_type];
}

const CartridgeTypeInfo[256] CART_TYPE_DATA =
{
	{ NO_MBC ,	false,	false,	false,	false,	false,	"No MBC, ROM Only"              }, // 0x00
	{ MBC1   , false,	false,	false,	false,	false,	"MBC1"                          }, // 0x01
	{ MBC1   , true ,	false,	false,	false,	false,	"MBC1 + RAM"                    }, // 0x02
	{ MBC1   , true ,	true ,	false,	false,	false,	"MBC1 + RAM + Battery"          },	// 0x03
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN"                       }, // 0x04
	{ MBC2   , false,	false,	false,	false,	false,	"MBC2"                          }, // 0x05
	{ MBC2   , true ,	true ,	false,	false,	false,	"MBC2 + RAM + Battery"          },	// 0x06
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN"                       }, // 0x07
	{ NO_MBC ,	true ,	false,	false,	false,	false,	"ROM + RAM"                     }, // 0x08
	{ NO_MBC ,	true ,	true ,	false,	false,	false,	"ROM + RAM + Battery"           },	// 0x09
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN"                       }, // 0x0A
	{ MMM01  , false,	false,	false,	false,	false,	"MMM01"                         }, // 0x0B
	{ MMM01  , true ,	false,	false,	false,	false,	"MMM01 + RAM"                   }, // 0x0C
	{ MMM01  , true ,	true ,	false,	false,	false,	"MMM01 + RAM + Battery"         },	// 0x0D
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN"                       }, // 0x0E
	{ MBC3   , false,	true ,	true ,	false,	false,	"MBC3 + Timer + Battery"        },	// 0x0F
	{ MBC3   , true ,	true ,	true ,	false,	false,	"MBC3 + RAM + Timer + Battery"  },	// 0x10
	{ MBC3   , false,	false,	false,	false,	false,	"MBC3"                          }, // 0x11
	{ MBC3   , true ,	false,	false,	false,	false,	"MBC3 + RAM"                    }, // 0x12
	{ MBC3   , true ,	true ,	false,	false,	false,	"MBC3 + RAM + Battery"          },	// 0x13
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN"                       }, // 0x14
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN"                       }, // 0x15
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN"                       }, // 0x16
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN"                       }, // 0x17
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN"                       }, // 0x18
	{ MBC5   , false,	false,	false,	false,	false,	"MBC5"                          }, // 0x19
	{ MBC5   , true ,	false,	false,	false,	false,	"MBC5 + RAM"                    }, // 0x1A
	{ MBC5   , true ,	true ,	false,	false,	false,	"MBC5 + RAM + Battery"          },	// 0x1B
	{ MBC5   , false,	false,	false,	true ,	false,	"MBC5 + Rumble"                 }, // 0x1C
	{ MBC5   , true ,	false,	false,	true ,	false,	"MBC5 + RAM + Rumble"           },	// 0x1D
	{ MBC5   , true ,	true ,	false,	true ,	false,	"MBC5 + RAM + Battery + Rumble" },	// 0x1E
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN"                       }, // 0x1F
	{ MBC6   , true ,	true ,	false,	false,	false,	"MBC6 + RAM + Battery"          },	// 0x20
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x21
	{ MBC7,		true,	true,	false,	false,	true,	"MBC7 + RAM + Battery + Accelerometer" },// 0x22
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x23
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x24
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x25
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x26
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x27
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x28
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x29
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x2A
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x2B
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x2C
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x2D
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x2E
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x2F
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x30
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x31
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x32
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x33
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x34
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x35
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x36
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x37
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x38
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x39
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x3A
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x3B
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x3C
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x3D
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x3E
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x3F
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x40
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x41
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x42
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x43
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x44
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x45
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x46
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x47
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x48
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x49
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x4A
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x4B
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x4C
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x4D
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x4E
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x4F
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x50
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x51
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x52
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x53
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x54
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x55
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x56
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x57
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x58
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x59
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x5A
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x5B
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x5C
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x5D
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x5E
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x5F
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x60
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x61
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x62
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x63
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x64
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x65
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x66
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x67
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x68
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x69
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x6A
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x6B
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x6C
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x6D
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x6E
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x6F
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x70
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x71
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x72
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x73
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x74
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x75
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x76
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x77
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x78
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x79
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x7A
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x7B
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x7C
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x7D
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x7E
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x7F
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x80
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x81
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x82
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x83
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x84
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x85
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x86
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x87
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x88
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x89
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x8A
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x8B
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x8C
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x8D
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x8E
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x8F
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x90
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x91
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x92
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x93
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x94
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x95
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x96
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x97
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x98
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x99
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x9A
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x9B
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x9C
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x9D
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x9E
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0x9F
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xA0
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xA1
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xA2
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xA3
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xA4
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xA5
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xA6
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xA7
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xA8
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xA9
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xAA
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xAB
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xAC
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xAD
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xAE
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xAF
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xB0
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xB1
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xB2
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xB3
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xB4
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xB5
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xB6
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xB7
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xB8
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xB9
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xBA
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xBB
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xBC
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xBD
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xBE
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xBF
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xC0
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xC1
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xC2
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xC3
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xC4
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xC5
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xC6
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xC7
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xC8
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xC9
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xCA
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xCB
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xCC
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xCD
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xCE
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xCF
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xD0
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xD1
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xD2
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xD3
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xD4
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xD5
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xD6
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xD7
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xD8
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xD9
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xDA
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xDB
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xDC
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xDD
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xDE
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xDF
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xE0
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xE1
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xE2
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xE3
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xE4
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xE5
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xE6
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xE7
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xE8
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xE9
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xEA
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xEB
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xEC
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xED
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xEE
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xEF
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xF0
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xF1
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xF2
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xF3
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xF4
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xF5
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xF6
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xF7
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xF8
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xF9
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xFA
	{ UNKNOWN,	false,	false,	false,	false,	false,	"UNKNOWN" },					// 0xFB
	{ POCKET_CAMERA ,	false,	false,	false,	false,	false,	"Pocket Camera"        }, // 0xFC
	{ BANDAI_TAMA5  ,	false,	false,	false,	false,	false,	"Bandai Tama5"         }, // 0xFD
	{ HUC3          , false,	false,	false,	false,	false,	"HuC3"                 }, // 0xFE
	{ HUC1          , true ,	true ,	false,	false,	false,	"HuC1 + RAM + Battery" }, // 0xFF
};