
// ELF64 header templates
// - https://en.wikipedia.org/wiki/Executable_and_Linkable_Format
// - https://gabi.xinuos.com/

use "src/ctx.yap"
use "src/ir.yap"


seq Tmpl::Consts
{
	ELF_HDR_SIZE = 0x40,
	PRG_HDR_SIZE = 0x38,
	HEADER_SIZE  = 
		Tmpl::Consts::ELF_HDR_SIZE + 
		Tmpl::Consts::PRG_HDR_SIZE ,
}

fn Tmpl::Header(ctx)
{
    // --- ELF header table ---
    Enc::Push8(ctx, 0x7f); // MAGIC
    Enc::Push8(ctx,  'E');
    Enc::Push8(ctx,  'L');
    Enc::Push8(ctx,  'F');

    Enc::Push8(ctx, 0x02); // 64-bit format
    Enc::Push8(ctx, 0x01); // little endian

    Enc::Push8(ctx, 0x01); // elf version 1 (still waiting for elf 2)
    Enc::Push8(ctx, 0x00); // ABI System V
    Enc::Push8(ctx, 0x00); // ABI Version 0

    // PADDING!!!!!
    // a hole 7 bytes >;3
    Enc::Push8(ctx, 0x00);
    Enc::Push8(ctx, 0x00);
    Enc::Push8(ctx, 0x00);
    Enc::Push8(ctx, 0x00);
    Enc::Push8(ctx, 0x00);
    Enc::Push8(ctx, 0x00);
    Enc::Push8(ctx, 0x00);

    Enc::Push16(ctx, 0x02); // ET_EXEC
    Enc::Push16(ctx, 0x3e); // AMD x86-64
    Enc::Push32(ctx, 0x01); // elf version 1 again

    put entry = Tmpl::Consts::HEADER_SIZE + Config::LOAD_ADDR;
    Enc::Push64(ctx, entry); // entry address = 0x400078
    Enc::Push64(ctx, 64   ); // phoff bytes
    Enc::Push64(ctx, 0    ); // shoff bytes
    Enc::Push32(ctx, 0x00 ); // flags = 0x0
    Enc::Push16(ctx, 64   ); // size of this header

    // the section information present here
    // gets backpatched by Section::Gen
    Enc::Push16(ctx, 56); // size of program header
    Enc::Push16(ctx, 1 ); // number of program headers
    Enc::Push16(ctx, 0 ); // size of section header
    Enc::Push16(ctx, 0 ); // number of section headers
    Enc::Push16(ctx, 0 ); // symbol table section header

    
    // --- program header ---
    Enc::Push32(ctx, 0x1              ); // PT_LOAD
    Enc::Push32(ctx, 0b111            ); // PF_X | PF_W | PF_R
    Enc::Push64(ctx, 0                ); // segment offset
    Enc::Push64(ctx, Config::LOAD_ADDR); // vaddr
    Enc::Push64(ctx, Config::LOAD_ADDR); // paddr (doesn't matter)

    // need to be patched
    put ctx.Ctx::Global::PATCH_FILE_SIZE = Enc::Addr(ctx);
    Enc::Push64(ctx, 0);  // file size
    put ctx.Ctx::Global::PATCH_MEM_SIZE  = Enc::Addr(ctx);
    Enc::Push64(ctx, 0);  // mem  size

    Enc::Push64(ctx, 0x1000); // align to page size
    
    // --- call stub ---

    // make sure processes parameters are accessible to main.
    // System V ABI, section 3.4 process init
    // (https://web.archive.org/web/20160706074221/http://www.x86-64.org/documentation/abi.pdf)

    // mov rax, [rsp]
    // mov rdi, [rsp+8]
    Enc::Push8(ctx, 72); Enc::Push8(ctx, 139); Enc::Push8(ctx,   4); Enc::Push8(ctx, 36);
    Enc::Push8(ctx, 72); Enc::Push8(ctx, 141); Enc::Push8(ctx, 124); Enc::Push8(ctx, 36); Enc::Push8(ctx, 8);

    // mov rbx, main (needs to be patched)
    Enc::REXW(ctx);
    Enc::Push8(ctx, 187); // B8 + 3 (3 -> rbx)
    put ctx.Ctx::Global::PATCH_MAIN = Enc::Addr(ctx);
    Enc::Push64(ctx, 0);
    // call *rbx
    Enc::Push8(ctx, 255);
    Enc::Push8(ctx, 211);

    // mov rdi, rax
    // mov rax, 60
    // syscall
    Enc::REXW(ctx); Enc::Push8(ctx, 137); Enc::Push8(ctx, 199);
    Enc::REXW(ctx); Enc::Push8(ctx, 199); Enc::Push8(ctx, 192); Enc::Push32(ctx, 60);
    Enc::Push8(ctx, 15); Enc::Push8(ctx, 5);

}


fn Tmpl::Finalize(ctx)
{
    put segment_size = Enc::Addr(ctx) - Config::LOAD_ADDR;
    put size_diff    = ctx.Ctx::Global::STATIC_OFFSET;

    put file_size = segment_size;
    put mem_size  = segment_size + size_diff;
    Enc::Patch64(ctx, ctx.Ctx::Global::PATCH_FILE_SIZE, file_size);
    Enc::Patch64(ctx, ctx.Ctx::Global::PATCH_MEM_SIZE,  mem_size);

    put main_node = HT::Get(ctx.Ctx::Global::DEF_TABLE, "main");
    put main_addr = main_node.IR::Node::ADDR; // must be REF node.
    Enc::Patch64(ctx, ctx.Ctx::Global::PATCH_MAIN, main_addr);
}

