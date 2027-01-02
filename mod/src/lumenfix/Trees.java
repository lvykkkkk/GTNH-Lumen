package lumenfix;

import com.gtnewhorizons.angelica.rendering.celeritas.AngelicaChunkBuilderMeshingTask;
import cpw.mods.fml.common.FMLCommonHandler;
import cpw.mods.fml.common.eventhandler.SubscribeEvent;
import cpw.mods.fml.common.gameevent.TickEvent;
import it.unimi.dsi.fastutil.ints.Int2IntMap;
import net.coderbot.iris.Iris;
import net.coderbot.iris.block_rendering.BlockRenderingSettings;
import net.minecraft.block.Block;
import net.minecraft.block.BlockLog;
import net.minecraft.client.Minecraft;
import net.minecraft.item.ItemStack;
import net.minecraft.world.World;
import net.minecraft.world.chunk.Chunk;
import net.minecraft.world.chunk.storage.ExtendedBlockStorage;
import net.minecraftforge.common.MinecraftForge;
import net.minecraftforge.event.world.ChunkEvent;
import net.minecraftforge.event.world.WorldEvent;
import net.minecraftforge.oredict.OreDictionary;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.IdentityHashMap;
import java.util.List;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;

/**
 * 告诉光影每片树叶的树干在哪，一整棵树才会是同一种季节颜色：光影自己只看得到近处的几格，枝杈多的大树会被它切成好几块颜色。
 * 搭区块画面时，把树叶在光影里的编号从 10004、10005、10009（不开花的）换成 20000 以上，多出来的就是树干在这片叶子的哪边，见 Grove.at 和光影的 lib/season.glsl。
 * 光影包里有 WHOLE_TREES 这个记号，才说明它认得这些编号；没有就什么都不改。
 */
public final class Trees {
    private static final int LEAVES = 10004, VINES = 10005, SHY = 10009, FIRST = 20000, MORE = 4096;
    private static final long KEEP = 5_000_000_000L;                                  // 算好的留五秒：一个区块有好几层，头一层算过，后面的接着用；以后树砍了、长了，区块重搭时再算

    private static final ConcurrentHashMap<Long, Chunk> CHUNKS = new ConcurrentHashMap<>();
    private static final ConcurrentHashMap<Long, Made> MADE = new ConcurrentHashMap<>();
    private static volatile Sorted sorted;
    private static volatile boolean on;
    private static int loaded = Integer.MIN_VALUE;
    private static String pack;

    private static final class Made {
        final Chunk chunk;
        final Sorted by;
        final Grove grove;
        final long when;
        Made(Chunk chunk, Sorted by, Grove grove, long when) { this.chunk = chunk; this.by = by; this.grove = grove; this.when = when; }
    }
    /** 哪些方块是树叶、哪些是木头，和这是照光影的哪一份编号分的。光影要到进了世界才把编号交出来，那时已经在搭画面了，所以用到时再看是不是最新的。 */
    private static final class Sorted {
        final Object from;
        final Map<Block, Byte> kinds = new IdentityHashMap<>();
        Sorted(Object from) { this.from = from; }
    }

    private Trees() { }

    static void install() throws Exception {
        final List<Class<?>> takes = new ArrayList<>(Arrays.asList(Block.class, int.class, int.class, int.class, int.class, net.minecraft.world.IBlockAccess.class,
            org.embeddedt.embeddium.impl.render.chunk.compile.ChunkBuildBuffers.class, com.gtnewhorizons.angelica.rendering.celeritas.iris.BlockRenderContext.class,
            org.embeddedt.embeddium.impl.render.chunk.terrain.material.Material.class, int.class));
        if (Patches.lit()) takes.add(byte.class);
        Patches.check(AngelicaChunkBuilderMeshingTask.class, "prepareEncode", takes.toArray(new Class<?>[0]));
        final Trees t = new Trees();
        MinecraftForge.EVENT_BUS.register(t);
        FMLCommonHandler.instance().bus().register(t);
    }

    private static long key(int x, int z) { return (long) x << 32 | z & 0xFFFFFFFFL; }

    @SubscribeEvent
    public void came(ChunkEvent.Load event) {
        final Chunk c = event.getChunk();
        final World w = c.field_76637_e;                                                  // 只有主世界有四季，别处不用认
        if (w != null && w == Minecraft.func_71410_x().field_71441_e && w.field_73011_w.field_76574_g == Season.OVERWORLD) {
            CHUNKS.put(key(c.field_76635_g, c.field_76647_h), c);
            for (int i = 0; i < 9; i++) MADE.remove(key(c.field_76635_g + i % 3 - 1, c.field_76647_h + i / 3 - 1));                // 周围的树冠可能伸过来，缺了这一块时算的不能再用
        }
    }
    @SubscribeEvent
    public void left(ChunkEvent.Unload event) {
        final Chunk c = event.getChunk();
        final long k = key(c.field_76635_g, c.field_76647_h);
        if (CHUNKS.remove(k, c)) MADE.remove(k);
    }
    @SubscribeEvent
    public void closed(WorldEvent.Unload event) {
        if (!event.world.field_72995_K) return;
        CHUNKS.clear();
        MADE.clear();
    }

    /** 光影重新加载过，就看看它认不认得这些编号、要不要季节。变了就把区块画面全部重搭一遍。 */
    @SubscribeEvent
    public void tick(TickEvent.ClientTickEvent event) {
        if (event.phase != TickEvent.Phase.START || Iris.getShaderPackLoadId() == loaded && Iris.getCurrentPackName() == pack) return;
        loaded = Iris.getShaderPackLoadId();
        pack = Iris.getCurrentPackName();
        final String season = Season.option("SEASON");
        final boolean want = "true".equals(Season.option("WHOLE_TREES")) && season != null && !season.equals("0");
        if (want == on) return;
        MADE.clear();
        on = want;
        final Minecraft mc = Minecraft.func_71410_x();
        if (mc.field_71441_e != null) mc.field_71438_f.func_72712_a();
    }

    /** 树叶照光影的编号认，木头照矿物词典里的原木认。 */
    private static Sorted sorted() {
        final Map<Block, Int2IntMap> numbers = BlockRenderingSettings.INSTANCE.getBlockMetaMatches();
        final Sorted now = sorted;
        return now != null && now.from == numbers ? now : sort(numbers);
    }
    private static synchronized Sorted sort(Map<Block, Int2IntMap> numbers) {
        if (sorted != null && sorted.from == numbers) return sorted;
        final Sorted made = new Sorted(numbers);
        final Map<Block, Byte> all = made.kinds;
        for (Object o : Block.field_149771_c) if (o instanceof BlockLog) all.put((Block) o, Grove.WOOD);
        for (ItemStack s : OreDictionary.getOres("logWood")) {
            final Block b = s == null || s.func_77973_b() == null ? null : Block.func_149634_a(s.func_77973_b());
            if (b != null && b != net.minecraft.init.Blocks.field_150350_a) all.put(b, Grove.WOOD);
        }
        if (numbers != null) for (Map.Entry<Block, Int2IntMap> e : numbers.entrySet()) {
            final Map<Integer, Integer> kinds = e.getValue();
            for (int id : kinds.values()) if (id == LEAVES || id == VINES || id == SHY) all.put(e.getKey(), Grove.LEAF);
        }
        return sorted = made;
    }

    /** 方块在光影里的编号。是树叶、又知道树干在哪，就把方位编进去。在搭区块画面的线程里调用。 */
    public static short number(short id, int x, int y, int z) {
        final int kind = id == LEAVES ? 0 : id == VINES ? 1 : id == SHY ? 2 : -1;
        if (kind < 0 || !on) return id;
        final int at = trunk(x, y, z);
        return at == 0 ? id : (short) (FIRST + kind * MORE + at);
    }

    private static int trunk(int x, int y, int z) {
        final long k = key(x >> 4, z >> 4), now = System.nanoTime();
        final Chunk c = CHUNKS.get(k);
        if (c == null) return 0;
        final Sorted by = sorted();
        Made m = MADE.get(k);
        if (m == null || m.chunk != c || m.by != by || now - m.when > KEEP) {
            try {
                m = new Made(c, by, new Grove(new Around(x >> 4, z >> 4, by.kinds), x >> 4, z >> 4), now);
            } catch (RuntimeException e) {                                              // 正好碰上主线程在改这个区块。这一片不认，下一片再试
                LumenFix.LOG.debug("没能认出这一带的树", e);
                return 0;
            }
            MADE.put(k, m);
            if (CHUNKS.get(k) != c) MADE.remove(k, m);                                  // 算的这会儿区块卸载了，别留着它
        }
        return m.grove.at(x & 15, y, z & 15);
    }

    /** 一个区块和它周围八个，读方块用。区块的数据主线程随时会改，最多读到旧的，不会出错。 */
    private static final class Around implements Grove.Land {
        private final Chunk[] near = new Chunk[9];
        private final int x0, z0;
        private final Map<Block, Byte> kinds;
        private Block last;
        private byte lastKind;

        Around(int chunkX, int chunkZ, Map<Block, Byte> kinds) {
            this.kinds = kinds;
            x0 = chunkX - 1;
            z0 = chunkZ - 1;
            for (int i = 0; i < 9; i++) near[i] = CHUNKS.get(key(x0 + i % 3, z0 + i / 3));
        }
        private Chunk chunk(int x, int z) { return near[((z >> 4) - z0) * 3 + (x >> 4) - x0]; }

        @Override
        public int top(int x, int z) {
            final Chunk c = chunk(x, z);
            return c == null ? -1 : c.field_76634_f[(z & 15) << 4 | x & 15] - 1;
        }

        @Override
        public byte kind(int x, int y, int z) {
            final ExtendedBlockStorage[] all = chunk(x, z).func_76587_i();
            final ExtendedBlockStorage s = y >> 4 < all.length ? all[y >> 4] : null;
            if (s == null) return Grove.NOTHING;
            final Block b = s.func_150819_a(x & 15, y & 15, z & 15);
            if (b == last) return lastKind;
            final Byte known = kinds.get(b);
            last = b;
            return lastKind = known != null ? known : b != null && b.func_149662_c() ? Grove.GROUND : Grove.NOTHING;
        }
    }
}
