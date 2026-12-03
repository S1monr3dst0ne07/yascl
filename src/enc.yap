
// AMD x86-64 instruction encoding.
// only necessary encodings are implemented.

// - https://www.felixcloutier.com/x86/
// - https://intel.github.io/SDM/
// - https://wiki.osdev.org/X86-64_Instruction_Encoding

fn Enc::Addr(ctx)   
{
	put output = ctx.Ctx::Global::OUTPUT;
	put size   = Dyn::Size(output);
	return size + Config::LOAD_ADDR;
}

fn Enc::PushDyn(ctx, value, count)
{
	put output = ctx.Ctx::Global::OUTPUT;

	lab loop;
		Dyn::Push(output, value & 0xff);
		put value = value >> 8;
		put count = count - 1;
	jump loop ~ count;
}

fn Enc::Push8 (ctx, bytes) { Enc::PushDyn(ctx, bytes, 1); }
fn Enc::Push16(ctx, bytes) { Enc::PushDyn(ctx, bytes, 2); }
fn Enc::Push32(ctx, bytes) { Enc::PushDyn(ctx, bytes, 4); }
fn Enc::Push64(ctx, bytes) { Enc::PushDyn(ctx, bytes, 8); }


fn Enc::PatchDyn(ctx, addr, value, count)
{
	put vaddr = addr - Config::LOAD_ADDR;
	put output = ctx.Ctx::Global::OUTPUT;

	put i = 0;
	lab loop;
		put Dyn::Ptr(output).(vaddr + i) = value & 0xff;
		put value = value >> 8;
		put i = i + 1;
	jump loop ~ i < count;
}

fn Enc::Patch32(ctx, addr, value) { Enc::PatchDyn(ctx, addr, value, 4); }
fn Enc::Patch64(ctx, addr, value) { Enc::PatchDyn(ctx, addr, value, 8); }

fn Enc::REXW(ctx) { Enc::Push8(ctx, 0x48); }



