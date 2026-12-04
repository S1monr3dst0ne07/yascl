
use "src/enc.yap"

seq Config
{
	LOAD_ADDR   = 0x400000, // load at 4 megabytes

    WORD_SIZE   = 8, // 8 bytes => 64-bit compiler
    PARAM_LIMIT = 7, // rax, rdi, rsi, rdx, r10, r8, r9, nice
}

fn Config::Regs()
{
	return [
		Enc::Regs::RAX,
		Enc::Regs::RDI,
		Enc::Regs::RSI,
		Enc::Regs::RDX,
		Enc::Regs::R10,
		Enc::Regs::R8,
		Enc::Regs::R9,
	];
}



