set -e
set -e
mkdir -p src/main/java/potatosword src/main/resources src/main/resources/assets/potatosword/lang src/main/resources/assets/potatosword/models/item src/main/resources/assets/potatosword/textures/entity src/main/resources/assets/potatosword/textures/gui src/main/resources/assets/potatosword/textures/item src/main/resources/data/potatosword/recipe

cat > settings.gradle << 'EOF'
pluginManagement {
    repositories {
        maven { url = 'https://maven.fabricmc.net/' }
        mavenCentral()
        gradlePluginPortal()
    }
}
rootProject.name = 'potatosword'
EOF

cat > build.gradle << 'EOF'
plugins { id 'fabric-loom' version '1.7.4' }
version = '1.7.0'
dependencies {
    minecraft 'com.mojang:minecraft:1.21.1'
    mappings loom.officialMojangMappings()
    modImplementation 'net.fabricmc:fabric-loader:0.16.5'
    modImplementation 'net.fabricmc.fabric-api:fabric-api:0.105.0+1.21.1'
}
tasks.withType(JavaCompile).configureEach { options.release = 21 }
EOF

cat > src/main/resources/fabric.mod.json << 'EOF'
{
  "schemaVersion": 1,
  "id": "potatosword",
  "version": "1.7.0",
  "name": "Potato Sword",
  "environment": "*",
  "entrypoints": { "main": ["potatosword.PotatoMod"], "client": ["potatosword.Client"] },
  "depends": { "minecraft": "1.21.1", "fabricloader": ">=0.16.0", "fabric-api": "*" }
}
EOF

cat > src/main/java/potatosword/PotatoMod.java << 'EOF'

package potatosword;

import net.fabricmc.api.ModInitializer;
import net.fabricmc.fabric.api.itemgroup.v1.FabricItemGroup;
import net.minecraft.core.Registry;
import net.minecraft.core.registries.BuiltInRegistries;
import net.minecraft.network.chat.Component;
import net.minecraft.resources.ResourceLocation;
import net.minecraft.world.item.*;

public class PotatoMod implements ModInitializer {
    public static ResourceLocation id(String path) {
        return ResourceLocation.fromNamespaceAndPath("potatosword", path);
    }

    @Override
    public void onInitialize() {
        Item sword = Registry.register(BuiltInRegistries.ITEM, id("potato_sword"),
            new PotatoSword(new Item.Properties().attributes(SwordItem.createAttributes(Tiers.IRON, 3, -2.4f))));
        Item tablet = Registry.register(BuiltInRegistries.ITEM, id("tablet"),
            new TabletItem(new Item.Properties().stacksTo(1)));
        Extras.register();
        Control.register();
        Scenes.register();
        King.register();
        Spidey.register();
        Burp.register();
        Rofl.register();
        Rescue.register();
        Patriot.register();
        Concert.register();
        SheepRevenge.register();
        Office.register();
        Furniture.register();
        Registry.register(BuiltInRegistries.CREATIVE_MODE_TAB, id("main"),
            FabricItemGroup.builder()
                .title(Component.translatable("itemGroup.potatosword"))
                .icon(() -> new ItemStack(sword))
                .displayItems((params, output) -> {
                    output.accept(sword);
                    output.accept(tablet);
                    for (Item item : Extras.all()) output.accept(item);
                })
                .build());
    }
}
EOF

cat > src/main/java/potatosword/Extras.java << 'EOF'
package potatosword;

import java.util.*;
import net.fabricmc.fabric.api.event.lifecycle.v1.ServerTickEvents;
import net.fabricmc.fabric.api.networking.v1.ServerPlayConnectionEvents;
import net.fabricmc.fabric.api.object.builder.v1.entity.FabricDefaultAttributeRegistry;
import net.minecraft.core.Registry;
import net.minecraft.core.particles.DustParticleOptions;
import net.minecraft.core.particles.ParticleTypes;
import net.minecraft.core.registries.BuiltInRegistries;
import net.minecraft.network.chat.Component;
import net.minecraft.server.level.ServerBossEvent;
import net.minecraft.server.level.ServerLevel;
import net.minecraft.server.level.ServerPlayer;
import net.minecraft.sounds.SoundEvent;
import net.minecraft.sounds.SoundEvents;
import net.minecraft.sounds.SoundSource;
import net.minecraft.tags.ItemTags;
import net.minecraft.world.*;
import net.minecraft.world.effect.*;
import net.minecraft.world.entity.*;
import net.minecraft.world.entity.ai.attributes.Attributes;
import net.minecraft.world.entity.animal.Chicken;
import net.minecraft.world.entity.item.ItemEntity;
import net.minecraft.world.entity.monster.Monster;
import net.minecraft.world.entity.player.Player;
import net.minecraft.world.item.*;
import net.minecraft.world.level.Level;
import net.minecraft.world.phys.Vec3;
import org.joml.Vector3f;

public class Extras {
    public static Item phone, pie, thermometer, slipper;
    public static final Item[] wands = new Item[7];
    public static EntityType<Kolobok> KOLOBOK;
        static final Random R = new Random();
    static final Map<UUID, Sickness> sick = new HashMap<>();

    static final String[] ILL = {"Картофельная лихорадка", "Прыгучая икота", "Куриный грипп", "Гигантизм",
        "Лилипутия", "Лунная болезнь", "Чих-телепорт", "Магнетизм",
        "Грипп", "Простуда", "Ангина", "Ветрянка", "Мигрень", "Отравление", "Аллергия", "Морская болезнь", "Деменция", "Шизофрения"};
    // сколько секунд длится каждая болезнь
    static final int[] SECONDS = {60, 30, 45, 60, 60, 45, 40, 40,
        90, 60, 60, 90, 45, 45, 50, 30, 60, 60};

    static final BossEvent.BossBarColor[] COLORS = {BossEvent.BossBarColor.GREEN, BossEvent.BossBarColor.BLUE,
        BossEvent.BossBarColor.WHITE, BossEvent.BossBarColor.PINK, BossEvent.BossBarColor.PURPLE,
        BossEvent.BossBarColor.YELLOW, BossEvent.BossBarColor.RED, BossEvent.BossBarColor.RED};
    static final String[] SPELLS = {"Вингардиум Левиоса", "Инсендио", "Ступефай", "Экспеллиармус", "Люмос",
        "Акцио", "Экспекто Патронум"};
    static final String[] WAND_IDS = {"wand_levitation", "wand_incendio", "wand_stupefy", "wand_expelliarmus", "wand_lumos", "wand_accio", "wand_patronum"};
    static final int[] SPELL_RGB = {0xB388FF, 0xFF6D00, 0xFF1744, 0xFF4081, 0xFFF59D, 0x40C4FF, 0xE0F7FA};

    static class Sickness {
        final int kind;
        final ServerBossEvent bar;
        int left, age;

        Sickness(int kind) {
            this.kind = kind;
            this.left = SECONDS[kind] * 20;
            this.bar = new ServerBossEvent(Component.literal(ILL[kind]),
                COLORS[kind % COLORS.length], BossEvent.BossBarOverlay.PROGRESS);
        }
    }

    static Item add(String name, Item item) {
        return Registry.register(BuiltInRegistries.ITEM, PotatoMod.id(name), item);
    }

    public static void register() {
        KOLOBOK = Registry.register(BuiltInRegistries.ENTITY_TYPE, PotatoMod.id("kolobok"),
            EntityType.Builder.<Kolobok>of(Kolobok::new, MobCategory.MONSTER)
                .sized(0.52f, 0.52f).eyeHeight(0.325f).clientTrackingRange(10).build("kolobok"));
        FabricDefaultAttributeRegistry.register(KOLOBOK, Monster.createMonsterAttributes());

        for (int i = 0; i < wands.length; i++) wands[i] = add(WAND_IDS[i], new Wand(i));
        slipper = add("slipper", new Slipper());
        phone = add("phone", new Magic(1));
        pie = add("pie", new Magic(2));
        thermometer = add("thermometer", new Magic(3));

        ServerPlayConnectionEvents.JOIN.register((handler, sender, server) -> {
            normal(handler.player);
            Sickness s = sick.get(handler.player.getUUID());
            if (s != null) s.bar.addPlayer(handler.player);
        });
        ServerPlayConnectionEvents.DISCONNECT.register((handler, server) -> {
            // болезнь не пропадает при выходе, только прячем полоску
            Sickness s = sick.get(handler.player.getUUID());
            if (s != null) s.bar.removeAllPlayers();
        });
    }

    static List<Item> all() {
        List<Item> items = new ArrayList<>(Arrays.asList(wands));
        items.addAll(Arrays.asList(Rofl.wands));
        items.addAll(List.of(slipper, phone, pie, thermometer));
        return items;
    }

    static void infect(ServerPlayer p) {
        if (sick.containsKey(p.getUUID())) {
            p.displayClientMessage(Component.literal("Ты уже болеешь, жди таймер"), true);
            return;
        }
        infect(p, R.nextInt(ILL.length));
    }

    static void infect(ServerPlayer p, int kind) {
        Sickness s = new Sickness(kind);
        sick.put(p.getUUID(), s);
        s.bar.addPlayer(p);
        p.displayClientMessage(Component.literal("Ты заболел: " + ILL[kind] + "! Пройдёт через " + Control.time(SECONDS[kind])), false);
        sound(p, SoundEvents.PANDA_SNEEZE);
    }


    static void cure(ServerPlayer p) {
        Sickness s = sick.remove(p.getUUID());
        if (s != null) {
            s.bar.removeAllPlayers();
            if (s.kind == DEMENTIA) remember(p);
        }
        normal(p);
    }

    static void normal(Player p) {
        set(p, 1.0, 0.08, 3.0);
    }

    static void set(Player p, double scale, double gravity, double safeFall) {
        p.getAttribute(Attributes.SCALE).setBaseValue(scale);
        p.getAttribute(Attributes.GRAVITY).setBaseValue(gravity);
        p.getAttribute(Attributes.SAFE_FALL_DISTANCE).setBaseValue(safeFall);
    }

    static void sound(ServerPlayer p, SoundEvent sound) {
        p.level().playSound(null, p.getX(), p.getY(), p.getZ(), sound, SoundSource.PLAYERS, 1f, 1f);
    }

    static void suffer(ServerPlayer p, Sickness s) {
        int k = s.kind;
        set(p, k == 3 ? 2.0 : k == 4 ? 0.4 : 1.0, k == 5 ? 0.02 : 0.08, k == 5 ? 20.0 : 3.0);
        s.bar.setProgress(s.left / (SECONDS[k] * 20f));
        if (s.age % 20 == 0) {
            s.bar.setName(Component.literal(ILL[k] + "  [" + Control.time((s.left + 19) / 20) + "]"));
        }
        s.age++;

        ServerLevel level = p.serverLevel();
        if (s.age % 40 == 0) {
            if (k == 0) {
                p.spawnAtLocation(Items.POTATO);
                level.sendParticles(ParticleTypes.SMOKE, p.getX(), p.getY() + 2, p.getZ(), 20, 0.3, 0.2, 0.3, 0.01);
            }
            if (k == 1) { p.setDeltaMovement(0, 0.7, 0); p.hurtMarked = true; }
            if (k == 2) {
                p.spawnAtLocation(Items.EGG);
                p.addEffect(new MobEffectInstance(MobEffects.SLOW_FALLING, 60, 0));
                sound(p, SoundEvents.CHICKEN_AMBIENT);
            }
        }
        if (k == 6 && s.age % 160 == 0) {
            sound(p, SoundEvents.PANDA_SNEEZE);
            p.randomTeleport(p.getX() + R.nextInt(13) - 6, p.getY() + 2, p.getZ() + R.nextInt(13) - 6, true);
        }
        if (k == 7) {
            for (Entity e : level.getEntities(p, p.getBoundingBox().inflate(8),
                    e -> e instanceof ItemEntity || e instanceof Mob)) {
                Vec3 pull = p.position().subtract(e.position()).normalize().scale(0.04);
                e.setDeltaMovement(e.getDeltaMovement().add(pull));
                e.hurtMarked = true;
            }
        }
        if (k == DEMENTIA) forget(p, s.age);
        if (k == SCHIZO) voices(p, s.age);
        if (s.age % 40 == 1) {
            switch (k) {
                case 8 -> { effect(p, MobEffects.MOVEMENT_SLOWDOWN, 0); effect(p, MobEffects.WEAKNESS, 0); }
                case 9 -> { effect(p, MobEffects.DIG_SLOWDOWN, 0); sound(p, SoundEvents.PANDA_SNEEZE); }
                case 10 -> { effect(p, MobEffects.HUNGER, 0); effect(p, MobEffects.WEAKNESS, 1); }
                case 11 -> {
                    effect(p, MobEffects.GLOWING, 0);
                    level.sendParticles(new DustParticleOptions(new Vector3f(0.2f, 0.9f, 0.3f), 1f),
                        p.getX(), p.getY() + 1, p.getZ(), 30, 0.4, 0.6, 0.4, 0);
                }
                case 12 -> effect(p, MobEffects.DARKNESS, 0);
                case 13 -> { effect(p, MobEffects.CONFUSION, 0); effect(p, MobEffects.HUNGER, 1); }
                case 14 -> {
                    sound(p, SoundEvents.PANDA_SNEEZE);
                    push(p, R.nextDouble() * 0.6 - 0.3, 0.25, R.nextDouble() * 0.6 - 0.3);
                }
                case 15 -> effect(p, MobEffects.CONFUSION, 0);
                default -> { }
            }
        }
        if (--s.left <= 0) {

            cure(p);
            p.displayClientMessage(Component.literal("Болезнь прошла сама."), false);
        }
    }

    static final int DEMENTIA = 16, SCHIZO = 17;

    // странные звуки и лица, которые видит и слышит только заболевший
    static void voices(ServerPlayer p, int age) {
        if (age % 10 == 1) Control.send(p, new TokPayload(Control.FACES, 30, 0, 0));
        if (age % 25 == 0 && R.nextInt(3) != 0) {
            SoundEvent[] strange = {SoundEvents.ENDERMAN_STARE, SoundEvents.CREEPER_PRIMED, SoundEvents.ZOMBIE_AMBIENT,
                SoundEvents.VILLAGER_AMBIENT, SoundEvents.WOODEN_DOOR_OPEN, SoundEvents.AMBIENT_CAVE.value()};
            p.playNotifySound(strange[R.nextInt(strange.length)], SoundSource.AMBIENT, 0.8f, 0.5f + R.nextFloat());
        }
    }
    static final String FORGOTTEN = "Что это?..";

    static void forget(ServerPlayer p, int age) {
        var inv = p.getInventory();
        // вещи теряют названия
        if (age % 20 == 0) {
            for (int i = 0; i < inv.getContainerSize(); i++) {
                ItemStack it = inv.getItem(i);
                if (!it.isEmpty() && !it.has(net.minecraft.core.component.DataComponents.CUSTOM_NAME)) {
                    it.set(net.minecraft.core.component.DataComponents.CUSTOM_NAME, Component.literal(FORGOTTEN));
                }
            }
        }
        // перемещаются по инвентарю
        if (age % 80 == 0) {
            for (int i = 0; i < 6; i++) {
                int a = R.nextInt(36), b = R.nextInt(36);
                ItemStack first = inv.getItem(a);
                inv.setItem(a, inv.getItem(b));
                inv.setItem(b, first);
            }
        }
        // иногда пропадают
        if (age % 300 == 0) {
            List<Integer> full = new ArrayList<>();
            for (int i = 0; i < 36; i++) if (!inv.getItem(i).isEmpty()) full.add(i);
            if (!full.isEmpty()) inv.setItem(full.get(R.nextInt(full.size())), ItemStack.EMPTY);
        }
        // непонятно куда телепает
        if (age % 160 == 0) {
            for (int i = 0; i < 10; i++) {
                if (p.randomTeleport(p.getX() + R.nextInt(61) - 30, p.getY() + R.nextInt(5),
                    p.getZ() + R.nextInt(61) - 30, true)) break;
            }
            p.displayClientMessage(Component.literal("Где я?.. Как я тут оказался?"), true);
        }
    }

    static void remember(ServerPlayer p) {
        var inv = p.getInventory();
        for (int i = 0; i < inv.getContainerSize(); i++) {
            ItemStack it = inv.getItem(i);
            var name = it.get(net.minecraft.core.component.DataComponents.CUSTOM_NAME);
            if (name != null && name.getString().equals(FORGOTTEN)) {
                it.remove(net.minecraft.core.component.DataComponents.CUSTOM_NAME);
            }
        }
    }

    static void effect(ServerPlayer p, net.minecraft.core.Holder<MobEffect> type, int power) {
        p.addEffect(new MobEffectInstance(type, 160, power));
    }


    static class Magic extends Item {
        final int type;

        Magic(int type) {
            super(new Item.Properties().stacksTo(1));
            this.type = type;
        }

        @Override
        public InteractionResultHolder<ItemStack> use(Level level, Player player, InteractionHand hand) {
            if (!level.isClientSide) {
                if (type == 1) Control.startTok((ServerPlayer) player);
                if (type == 2) summon((ServerLevel) level, player);
                if (type == 3) infect((ServerPlayer) player);
            }
            player.getCooldowns().addCooldown(this, 100);
            return InteractionResultHolder.sidedSuccess(player.getItemInHand(hand), level.isClientSide);
        }
    }

    static class Wand extends Item {
        final int spell;

        Wand(int spell) {
            super(new Item.Properties().stacksTo(1));
            this.spell = spell;
        }

        @Override
        public InteractionResultHolder<ItemStack> use(Level level, Player player, InteractionHand hand) {
            if (!level.isClientSide) cast((ServerPlayer) player, spell);
            player.getCooldowns().addCooldown(this, 15);
            return InteractionResultHolder.sidedSuccess(player.getItemInHand(hand), level.isClientSide);
        }
    }

    static class Slipper extends Item {
        Slipper() {
            super(new Item.Properties().stacksTo(1));
        }

        @Override
        public boolean hurtEnemy(ItemStack stack, LivingEntity target, LivingEntity attacker) {
            target.knockback(3.0, attacker.getX() - target.getX(), attacker.getZ() - target.getZ());
            target.hurtMarked = true;
            target.level().playSound(null, target.getX(), target.getY(), target.getZ(),
                SoundEvents.SLIME_BLOCK_FALL, SoundSource.PLAYERS, 2f, 0.6f);
            if (attacker instanceof ServerPlayer p) p.displayClientMessage(Component.literal("ШЛЁП! Мама передаёт привет"), true);
            return true;
        }
    }

    static void cast(ServerPlayer player, int n) {
        player.displayClientMessage(Component.literal(SPELLS[n] + "!"), true);
        sound(player, SoundEvents.EVOKER_CAST_SPELL);
        ServerLevel level = player.serverLevel();
        int c = SPELL_RGB[n];
        DustParticleOptions dust = new DustParticleOptions(
            new Vector3f((c >> 16 & 255) / 255f, (c >> 8 & 255) / 255f, (c & 255) / 255f), 1.3f);
        Vec3 look = player.getLookAngle();
        for (int i = 2; i < 32; i++) {
            Vec3 at = player.getEyePosition().add(look.scale(i * 0.5));
            level.sendParticles(dust, at.x, at.y - 0.2, at.z, 2, 0.08, 0.08, 0.08, 0);
        }
        if (n == 4) {
            player.addEffect(new MobEffectInstance(MobEffects.NIGHT_VISION, 1200, 0));
            return;
        }
        for (Entity e : level.getEntities(player, player.getBoundingBox().inflate(16))) {
            Vec3 to = e.getBoundingBox().getCenter().subtract(player.getEyePosition()).normalize();
            if (n == 6) {
                if (e instanceof Monster) push(e, to.x * 2.5, 0.7, to.z * 2.5);
                continue;
            }
            if (to.dot(look) < 0.95 || !player.hasLineOfSight(e)) continue;
            if (n == 5) { push(e, -to.x * 1.5, 0.4 - to.y, -to.z * 1.5); continue; }
            if (!(e instanceof LivingEntity t)) continue;
            if (n == 0) t.addEffect(new MobEffectInstance(MobEffects.LEVITATION, 80, 1));
            if (n == 1) t.igniteForSeconds(5);
            if (n == 2) t.addEffect(new MobEffectInstance(MobEffects.MOVEMENT_SLOWDOWN, 100, 6));
            if (n == 3) push(t, look.x * 2, 0.6, look.z * 2);
        }
    }

    static void push(Entity e, double x, double y, double z) {
        e.setDeltaMovement(x, y, z);
        e.hurtMarked = true;
    }

    static void summon(ServerLevel level, Player player) {
        Kolobok k = KOLOBOK.create(level);
        k.moveTo(player.getX() + 6, player.getY() + 1, player.getZ(), 0, 0);
        k.setSize(6, true);
        k.setCustomName(Component.literal("Колобок"));
        k.setPersistenceRequired();
        level.addFreshEntity(k);
    }
}
EOF

cat > src/main/java/potatosword/Scenes.java << 'EOF'
package potatosword;

import java.util.*;
import net.fabricmc.fabric.api.event.lifecycle.v1.ServerLifecycleEvents;
import net.fabricmc.fabric.api.event.lifecycle.v1.ServerTickEvents;
import net.minecraft.core.BlockPos;
import net.minecraft.core.Registry;
import net.minecraft.core.particles.DustParticleOptions;
import net.minecraft.core.particles.ParticleTypes;
import net.minecraft.core.registries.BuiltInRegistries;
import net.minecraft.network.chat.Component;
import net.minecraft.server.MinecraftServer;
import net.minecraft.server.level.ServerLevel;
import net.minecraft.server.level.ServerPlayer;
import net.minecraft.sounds.SoundEvents;
import net.minecraft.sounds.SoundSource;
import net.minecraft.world.entity.EntityType;
import net.minecraft.world.entity.npc.Villager;
import net.minecraft.world.item.Item;
import net.minecraft.world.level.Level;
import net.minecraft.world.level.block.Blocks;
import net.minecraft.world.level.levelgen.Heightmap;
import net.minecraft.world.phys.Vec3;
import org.joml.Vector3f;

public class Scenes {
    static final Random R = new Random();
    static int godTicks = -1, sovaTicks = -1;
    static ServerLevel godLevel, sovaLevel;
    static Vec3 godPos, house;
    static UUID target;

    static void register() {
        Registry.register(BuiltInRegistries.ITEM, PotatoMod.id("oldgod"), new Item(new Item.Properties()));
        ServerTickEvents.END_SERVER_TICK.register(Scenes::tick);
        ServerLifecycleEvents.SERVER_STOPPING.register(Scenes::stop);
    }

    static void command(ServerLevel level, String cmd) {
        MinecraftServer server = level.getServer();
        server.getCommands().performPrefixedCommand(
            server.createCommandSourceStack().withLevel(level).withSuppressedOutput(), cmd);
    }

    static String at(Vec3 v) {
        return String.format(Locale.ROOT, "%.2f %.2f %.2f", v.x, v.y, v.z);
    }

    static void display(ServerLevel level, Vec3 pos, String item, String tag, int scale, String rotation) {
        command(level, "summon minecraft:item_display " + at(pos) + " {item:{id:\"" + item + "\",count:1},"
            + "billboard:\"center\",teleport_duration:1,brightness:{sky:15,block:15},Tags:[\"potato_temp\",\"" + tag + "\"],"
            + "transformation:{translation:[0f,0f,0f],scale:[" + scale + "f," + scale + "f," + scale + "f],"
            + "left_rotation:" + rotation + ",right_rotation:[0f,0f,0f,1f]}}");
    }

    // ---------- СТАРЫЙ БОГ ----------
    static void god(ServerPlayer p) {
        if (godTicks >= 0) return;
        godLevel = p.serverLevel();
        Vec3 look = p.getLookAngle().multiply(1, 0, 1).normalize();
        godPos = p.position().add(look.scale(12)).add(0, 6, 0);
        target = p.getUUID();
        godTicks = 0;
        display(godLevel, godPos, "potatosword:oldgod", "potato_god", 8, "[0f,0f,0f,1f]");
        godLevel.getServer().tickRateManager().setTickRate(10f); // время в 2 раза медленнее
        Control.title(p, "СТАРЫЙ БОГ ЗДЕСЬ");
        Extras.sound(p, SoundEvents.BEACON_ACTIVATE);
    }

    static void lasers(ServerPlayer p) {
        Vec3 toPlayer = p.position().subtract(godPos).multiply(1, 0, 1).normalize();
        Vec3 right = new Vec3(toPlayer.z, 0, -toPlayer.x);
        double angle = R.nextDouble() * Math.PI * 2, dist = 5 + R.nextInt(14);
        int x = (int) Math.floor(p.getX() + Math.cos(angle) * dist);
        int z = (int) Math.floor(p.getZ() + Math.sin(angle) * dist);
        Vec3 hit = new Vec3(x + 0.5, godLevel.getHeight(Heightmap.Types.MOTION_BLOCKING, x, z), z + 0.5);
        DustParticleOptions red = new DustParticleOptions(new Vector3f(1f, 0.05f, 0.05f), 1.5f);
        for (double side : new double[] {-0.41, 0.34}) {
            Vec3 eye = godPos.add(right.scale(side)).add(0, 0.38, 0).add(toPlayer.scale(0.2));
            Vec3 line = hit.subtract(eye);
            int steps = (int) (line.length() * 3);
            for (int i = 0; i <= steps; i++) {
                Vec3 v = eye.add(line.scale(i / (double) steps));
                godLevel.sendParticles(red, v.x, v.y, v.z, 1, 0, 0, 0, 0);
            }
        }
        godLevel.playSound(null, hit.x, hit.y, hit.z, SoundEvents.GUARDIAN_ATTACK, SoundSource.HOSTILE, 1f, 2f);
        godLevel.explode(null, hit.x, hit.y, hit.z, 1.5f, Level.ExplosionInteraction.TNT);
    }

    // ---------- СОВА НА СКАКАЛКЕ ----------
    static void sova(ServerPlayer p) {
        if (sovaTicks >= 0) return;
        sovaLevel = p.serverLevel();
        Vec3 look = p.getLookAngle().multiply(1, 0, 1).normalize();
        Vec3 far = p.position().add(look.scale(26));
        int x = (int) Math.floor(far.x), z = (int) Math.floor(far.z);
        house = new Vec3(x, sovaLevel.getHeight(Heightmap.Types.MOTION_BLOCKING_NO_LEAVES, x, z), z);
        sovaTicks = 0;
        for (ServerPlayer other : sovaLevel.getServer().getPlayerList().getPlayers()) {
            Control.send(other, new TokPayload(Control.CARD, 70, 0, 0));
            Extras.sound(other, SoundEvents.ELDER_GUARDIAN_CURSE);
        }
    }

    static void build() {
        BlockPos base = BlockPos.containing(house);
        for (int x = -3; x <= 3; x++) {
            for (int z = -3; z <= 3; z++) {
                for (int y = -1; y <= 4; y++) {
                    boolean wall = Math.abs(x) == 3 || Math.abs(z) == 3;
                    var block = y == -1 || y == 4 ? Blocks.OAK_PLANKS
                        : !wall ? Blocks.AIR
                        : Math.abs(x) == 3 && Math.abs(z) == 3 ? Blocks.OAK_LOG
                        : y == 1 && (x == 0 || z == 0) ? Blocks.GLASS
                        : Blocks.OAK_PLANKS;
                    sovaLevel.setBlockAndUpdate(base.offset(x, y, z), block.defaultBlockState());
                }
            }
        }
        resident("Мама", -1);
        resident("Папа", 1);
    }

    static void resident(String name, int dx) {
        Villager v = EntityType.VILLAGER.create(sovaLevel);
        v.moveTo(house.x + dx + 0.5, house.y, house.z + 0.5, 0, 0);
        v.setCustomName(Component.literal(name));
        v.setCustomNameVisible(true);
        v.setNoAi(true);
        v.addTag(Control.TAG);
        sovaLevel.addFreshEntity(v);
    }

    static void tick(MinecraftServer server) {
        if (godTicks >= 0) {
            ServerPlayer p = server.getPlayerList().getPlayer(target);
            if (p == null || p.serverLevel() != godLevel || ++godTicks > 150) {
                endGod(server);
            } else if (godTicks % 8 == 0) {
                lasers(p);
            }
        }
        if (sovaTicks < 0) return;
        sovaTicks++;
        if (sovaTicks == 70) build();
        if (sovaTicks == 150) {
            for (int i = -1; i <= 1; i++) {
                display(sovaLevel, house.add(i * 5, 40, i * 2), "minecraft:firework_rocket", "potato_rocket", 4,
                    "[0f,0f,-0.9239f,0.3827f]");
            }
            sovaLevel.playSound(null, house.x, house.y, house.z, SoundEvents.FIREWORK_ROCKET_LAUNCH, SoundSource.HOSTILE, 6f, 0.5f);
        }
        if (sovaTicks > 150 && sovaTicks < 190) {
            command(sovaLevel, "execute as @e[tag=potato_rocket] at @s run tp @s ~ ~-1 ~");
            double y = house.y + 40 - (sovaTicks - 150);
            for (int i = -1; i <= 1; i++) {
                sovaLevel.sendParticles(ParticleTypes.FLAME, house.x + i * 5, y + 2, house.z + i * 2, 8, 0.2, 0.6, 0.2, 0.02);
                sovaLevel.sendParticles(ParticleTypes.LARGE_SMOKE, house.x + i * 5, y + 3, house.z + i * 2, 6, 0.3, 0.8, 0.3, 0.01);
            }
        }
        if (sovaTicks >= 190) {
            command(sovaLevel, "kill @e[tag=potato_rocket]");
            sovaLevel.explode(null, house.x, house.y + 1, house.z, 10f, true, Level.ExplosionInteraction.TNT);
            sovaLevel.sendParticles(ParticleTypes.EXPLOSION_EMITTER, house.x, house.y + 3, house.z, 12, 4, 3, 4, 0);
            sovaTicks = -1;
        }
    }

    static void endGod(MinecraftServer server) {
        command(godLevel, "kill @e[tag=potato_god]");
        server.tickRateManager().setTickRate(20f);
        godTicks = -1;
    }

    static void stop(MinecraftServer server) {
        if (godTicks >= 0) endGod(server);
        if (sovaTicks >= 0) command(sovaLevel, "kill @e[tag=potato_rocket]");
        sovaTicks = -1;
    }
}
EOF

cat > src/main/java/potatosword/EggScreen.java << 'EOF'
package potatosword;

import net.fabricmc.fabric.api.client.networking.v1.ClientPlayNetworking;
import net.minecraft.client.gui.GuiGraphics;
import net.minecraft.client.gui.screens.Screen;
import net.minecraft.network.chat.Component;
import net.minecraft.sounds.SoundEvents;

public class EggScreen extends Screen {
    int stage, t, chosen;

    EggScreen() {
        super(Component.literal("Сюрприз"));
    }

    @Override
    public boolean isPauseScreen() { return false; }

    @Override
    public boolean shouldCloseOnEsc() { return false; }

    @Override
    public void renderBackground(GuiGraphics g, int mx, int my, float delta) {
        g.fill(0, 0, width, height, 0xC0140C20);
    }

    int eggX(int i) { return width / 2 + (int) ((i - 1.5) * width / 6); }
    int size() { return Math.min(width / 14, height / 8); }

    void next(int to) {
        stage = to;
        t = 0;
        if (minecraft.player != null) minecraft.player.playSound(SoundEvents.ITEM_PICKUP, 1f, 1f);
    }

    @Override
    public void tick() {
        t++;
        if (stage == 0 && t > 100) { chosen = 1; next(1); }        // не выбрал - выберется сам
        else if (stage == 1 && t > 16) next(2);
        else if (stage == 2 && t > 80) next(3);
        else if (stage == 3 && t > 60) {
            ClientPlayNetworking.send(new TokPayload(Control.EGGS_DONE, 0, 0, 0));
            Client.sdvgTicks = 600;
            onClose();
        }
    }

    @Override
    public boolean mouseClicked(double mx, double my, int button) {
        int r = size();
        if (stage == 0) {
            for (int i = 0; i < 4; i++) {
                if (Math.abs(mx - eggX(i)) <= r && Math.abs(my - height / 2) <= r * 1.4) {
                    chosen = i;
                    next(1);
                    return true;
                }
            }
        } else if (stage == 2 && Math.abs(mx - width / 2) <= r * 1.5 && Math.abs(my - height / 2) <= r * 2) {
            next(3);
            return true;
        }
        return false;
    }

    static void egg(GuiGraphics g, int cx, int cy, int rw, int rh, int top, int bottom, int from, int to) {
        for (int dy = from; dy < to; dy++) {
            double k = dy / (double) rh;
            int w = (int) (rw * Math.sqrt(Math.max(0, 1 - k * k)) * (k < 0 ? 1 + k * 0.15 : 1));
            g.fill(cx - w, cy + dy, cx + w, cy + dy + 1, dy < 0 ? top : bottom);
            g.fill(cx - w / 2 - 1, cy + dy, cx - w / 2 + 2, cy + dy + 1, 0x50FFFFFF);
        }
    }

    @Override
    public void render(GuiGraphics g, int mx, int my, float delta) {
        super.render(g, mx, my, delta);
        int r = size(), cx = width / 2, cy = height / 2;
        float time = t + delta;
        if (stage == 0 || stage == 1) {
            float move = stage == 0 ? 0 : Math.min(1f, time / 14f);
            for (int i = 0; i < 4; i++) {
                if (stage == 1 && i != chosen && move > 0.6f) continue;
                int x = i == chosen && stage == 1 ? (int) (eggX(i) + (cx - eggX(i)) * move) : eggX(i);
                boolean hover = stage == 0 && Math.abs(mx - x) <= r && Math.abs(my - cy) <= r * 1.4;
                int rr = hover ? r + 3 : r, rh = (int) (rr * 1.4);
                egg(g, x, cy, rr, rh, 0xFFF4F4F8, 0xFF7A3FD1, -rh, rh);
                g.drawCenteredString(font, "★", x, cy - rh / 2, 0xFFCC33);
                g.drawCenteredString(font, "СЮРПРИЗ", x, cy + 4, 0xFFFFFF);
            }
            if (stage == 0) {
                Client.big(g, font, Component.literal("Выбери яйцо").getVisualOrderText(), cx, height / 6, 1.6f, 0xFFCC44);
                g.drawCenteredString(font, "Нажми на одно из четырёх яиц", cx, height * 4 / 5, 0xFFFFFF);
            }
        } else if (stage == 2) {
            int rw = (int) (r * 1.3), rh = r * 2;
            egg(g, cx, cy, rw, rh, 0xFFFFC928, 0xFFF2A900, -rh, rh);
            g.fill(cx - rw, cy - 1, cx + rw, cy + 2, 0xFFB97A00);
            g.fill(cx - r / 3, cy - 4, cx + r / 3, cy + 6, 0xFFFFD95A);
            Client.big(g, font, Component.literal("Открой капсулу").getVisualOrderText(), cx, height / 6, 1.6f, 0xFFCC44);
            g.drawCenteredString(font, "Нажми на жёлтую капсулу", cx, height * 4 / 5, 0xFFFFFF);
        } else {
            float open = Math.min(1f, time / 16f);
            int rw = (int) (r * 1.3), rh = r * 2, gap = (int) (open * height / 2);
            egg(g, cx - gap / 3, cy - gap, rw, rh, 0xFFFFC928, 0xFFF2A900, -rh, 0);
            egg(g, cx + gap / 3, cy + gap, rw, rh, 0xFFFFC928, 0xFFF2A900, 0, rh);
            int pw = (int) (width * 0.25 * (0.4 + 0.6 * open)), ph = pw / 3;
            g.fill(cx - pw, cy - ph, cx + pw, cy + ph, 0xFFFBEBC0);
            g.fill(cx + pw - 8, cy - ph, cx + pw, cy - ph + 8, 0xFFD9BC80);
            String text = "У ВАС СДВГ";
            float scale = pw * 1.4f / font.width(text);
            g.pose().pushPose();
            g.pose().translate((float) cx, (float) cy, 0f);
            g.pose().scale(scale, scale, 1f);
            g.drawString(font, text, -font.width(text) / 2, -4, 0x2A1E10, false);
            g.pose().popPose();
        }
    }
}
EOF

cat > src/main/java/potatosword/King.java << 'EOF'
package potatosword;

import java.lang.reflect.Field;
import net.fabricmc.fabric.api.event.lifecycle.v1.ServerTickEvents;
import net.minecraft.core.BlockPos;
import net.minecraft.core.particles.ParticleTypes;
import net.minecraft.network.chat.Component;
import net.minecraft.server.MinecraftServer;
import net.minecraft.server.level.ServerBossEvent;
import net.minecraft.server.level.ServerLevel;
import net.minecraft.server.level.ServerPlayer;
import net.minecraft.sounds.SoundEvents;
import net.minecraft.sounds.SoundSource;
import net.minecraft.world.BossEvent;
import net.minecraft.world.entity.ai.attributes.Attributes;
import net.minecraft.world.entity.boss.enderdragon.EndCrystal;
import net.minecraft.world.entity.boss.enderdragon.EnderDragon;
import net.minecraft.world.entity.projectile.Snowball;
import net.minecraft.world.item.ItemStack;
import net.minecraft.world.level.Level;
import net.minecraft.world.level.dimension.end.EndDragonFight;
import net.minecraft.world.level.levelgen.Heightmap;
import net.minecraft.world.phys.Vec3;

public class King {
    static final String TAG = "potato_king";
    static EnderDragon hidden;
    static boolean defeated;

    static void register() {
        ServerTickEvents.END_SERVER_TICK.register(King::replaceDragon);
        net.fabricmc.fabric.api.event.lifecycle.v1.ServerLifecycleEvents.SERVER_STOPPING.register(server -> {
            hidden = null;
            defeated = false;
        });
    }

    // убираем дракона и ставим вместо него Короля Колобка
    static void replaceDragon(MinecraftServer server) {
        ServerLevel end = server.getLevel(Level.END);
        if (end == null || end.getDragonFight() == null) return;
        for (EnderDragon dragon : java.util.List.copyOf(end.getDragons())) {
            hidden = dragon;
            if (defeated) {
                end.getDragonFight().setDragonKilled(dragon);
                defeated = false;
            } else if (end.getEntities(Extras.KOLOBOK, k -> k.getTags().contains(TAG) && k.isAlive()).isEmpty()) {
                summon(end, new Vec3(0.5, 90, 0.5));
            }
            dragon.discard();
        }
    }

    static void summon(ServerLevel level, Vec3 pos) {
        Kolobok k = Extras.KOLOBOK.create(level);
        if (k == null) return;
        k.addTag(TAG);
        k.setSize(10, true);
        k.getAttribute(Attributes.MAX_HEALTH).setBaseValue(600);
        k.getAttribute(Attributes.ATTACK_DAMAGE).setBaseValue(6);
        k.setHealth(600);
        k.moveTo(pos.x, pos.y, pos.z, 0, 0);
        k.setPersistenceRequired();
        k.setCustomName(Component.literal("Король Колобок"));
        level.addFreshEntity(k);
    }

    static void defeated(ServerLevel level) {
        EndDragonFight fight = level.getDragonFight();
        if (fight == null) return;
        if (hidden != null) fight.setDragonKilled(hidden);
        else defeated = true;
    }

    // берём полоску дракона (поиск по типу поля, чтобы не зависеть от имён)
    static ServerBossEvent dragonBar(ServerLevel level) {
        if (level.dimension() != Level.END || level.getDragonFight() == null) return null;
        try {
            for (Field f : EndDragonFight.class.getDeclaredFields()) {
                if (f.getType() == ServerBossEvent.class) {
                    f.setAccessible(true);
                    return (ServerBossEvent) f.get(level.getDragonFight());
                }
            }
        } catch (ReflectiveOperationException e) {
            return null;
        }
        return null;
    }
}
EOF

cat > src/main/java/potatosword/Burp.java << 'EOF'
package potatosword;

import java.util.*;
import net.fabricmc.fabric.api.event.lifecycle.v1.ServerTickEvents;
import net.minecraft.core.BlockPos;
import net.minecraft.core.component.DataComponents;
import net.minecraft.core.particles.BlockParticleOption;
import net.minecraft.core.particles.DustParticleOptions;
import net.minecraft.core.particles.ParticleTypes;
import net.minecraft.server.MinecraftServer;
import net.minecraft.server.level.ServerLevel;
import net.minecraft.server.level.ServerPlayer;
import net.minecraft.sounds.SoundEvents;
import net.minecraft.sounds.SoundSource;
import net.minecraft.world.entity.LivingEntity;
import net.minecraft.world.level.block.Blocks;
import net.minecraft.world.level.block.state.BlockState;
import net.minecraft.world.phys.AABB;
import net.minecraft.world.phys.Vec3;
import org.joml.Vector3f;

public class Burp {
    static final double CHANCE = 0.2;
    static final Random R = new Random();
    static final Map<UUID, Integer> eating = new HashMap<>();
    static final List<Wave> waves = new ArrayList<>();

    static class Wave {
        final ServerLevel level;
        final ServerPlayer owner;
        final Vec3 start, dir, side;
        final Set<UUID> hit = new HashSet<>();
        int step = 1;

        Wave(ServerPlayer p) {
            level = p.serverLevel();
            owner = p;
            start = p.position();
            dir = Vec3.directionFromRotation(0, p.getYRot());
            side = new Vec3(-dir.z, 0, dir.x);
        }
    }

    static void register() {
        ServerTickEvents.END_SERVER_TICK.register(Burp::tick);
    }

    static void tick(MinecraftServer server) {
        for (ServerPlayer p : server.getPlayerList().getPlayers()) {
            boolean food = p.isUsingItem() && p.getUseItem().has(DataComponents.FOOD);
            int left = food ? p.getUseItemRemainingTicks() : 0;
            Integer before = eating.get(p.getUUID());
            // доел: раньше оставался 1 тик, а теперь еда кончилась или началась новая
            if (before != null && before <= 1 && (!food || left > before) && p.isAlive()
                    && R.nextDouble() < CHANCE) burp(p);
            if (food) eating.put(p.getUUID(), left);
            else eating.remove(p.getUUID());
        }
        for (int i = waves.size() - 1; i >= 0; i--) {
            Wave w = waves.get(i);
            advance(w);
            advance(w);
            if (w.step > 24) waves.remove(i);
        }
    }

    static void burp(ServerPlayer p) {
        waves.add(new Wave(p));
        ServerLevel level = p.serverLevel();
        level.playSound(null, p.blockPosition(), SoundEvents.PLAYER_BURP, SoundSource.PLAYERS, 6f, 0.4f);
        level.playSound(null, p.blockPosition(), SoundEvents.WARDEN_SONIC_BOOM, SoundSource.PLAYERS, 2f, 0.8f);
        Control.title(p, "СУПЕР ОТРЫЖКА");
    }

    static void advance(Wave w) {
        if (w.step > 24) return;
        ServerLevel level = w.level;
        int d = w.step++;
        Vec3 center = w.start.add(w.dir.scale(d));
        double half = 1.5 + d * 0.2;
        // разрушаем всё от уровня ног и выше, пол остаётся
        for (double off = -half; off <= half; off += 0.5) {
            Vec3 at = center.add(w.side.scale(off));
            for (int y = 0; y <= 4; y++) {
                BlockPos pos = BlockPos.containing(at.x, w.start.y + y + 0.1, at.z);
                BlockState state = level.getBlockState(pos);
                float hard = state.getDestroySpeed(level, pos);
                if (state.isAir() || hard < 0 || hard >= 50 || state.hasBlockEntity()) continue;
                level.setBlockAndUpdate(pos, Blocks.AIR.defaultBlockState());
                if (R.nextInt(5) == 0) {
                    level.sendParticles(new BlockParticleOption(ParticleTypes.BLOCK, state),
                        pos.getX() + 0.5, pos.getY() + 0.5, pos.getZ() + 0.5, 8, 0.3, 0.3, 0.3, 0.2);
                }
            }
        }
        for (LivingEntity e : level.getEntitiesOfClass(LivingEntity.class,
                new AABB(center, center).inflate(half, 4, half))) {
            if (e == w.owner || !w.hit.add(e.getUUID())) continue;
            e.hurt(level.damageSources().playerAttack(w.owner), 14f);
            e.push(w.dir.x * 3, 0.9, w.dir.z * 3);
            e.hurtMarked = true;
        }
        // красивая дуга: зелёный, жёлтый, бирюзовый
        DustParticleOptions[] colors = {
            new DustParticleOptions(new Vector3f(0.4f, 1f, 0.2f), 2f),
            new DustParticleOptions(new Vector3f(1f, 0.9f, 0.2f), 2f),
            new DustParticleOptions(new Vector3f(0.2f, 0.9f, 1f), 2f)
        };
        for (int i = 0; i <= 24; i++) {
            double a = Math.PI * i / 24;
            Vec3 v = center.add(w.side.scale(Math.cos(a) * half));
            double y = w.start.y + 0.3 + Math.sin(a) * half * 0.8;
            level.sendParticles(colors[d % 3], v.x, y, v.z, 2, 0.1, 0.1, 0.1, 0);
        }
        level.sendParticles(ParticleTypes.CLOUD, center.x, w.start.y + 1, center.z, 10, half / 2, 0.8, half / 2, 0.1);
        if (d % 4 == 1) level.sendParticles(ParticleTypes.SONIC_BOOM, center.x, w.start.y + 1.4, center.z, 1, 0, 0, 0, 0);
    }
}
EOF

cat > src/main/java/potatosword/DiverseVillagerRenderer.java << 'EOF'
package potatosword;

import com.mojang.blaze3d.platform.NativeImage;
import java.io.IOException;
import java.io.InputStream;
import java.util.HashMap;
import java.util.Map;
import net.minecraft.client.Minecraft;
import net.minecraft.client.renderer.entity.EntityRendererProvider;
import net.minecraft.client.renderer.entity.VillagerRenderer;
import net.minecraft.client.renderer.texture.DynamicTexture;
import net.minecraft.resources.ResourceLocation;
import net.minecraft.world.entity.npc.Villager;

public class DiverseVillagerRenderer extends VillagerRenderer {
    private static final ResourceLocation BASE =
        ResourceLocation.withDefaultNamespace("textures/entity/villager/villager.png");
    private static final Map<Integer, ResourceLocation> TONES = new HashMap<>();
    // множители цвета кожи: средний и тёмный
    private static final float[][] SKIN = {{0.78f, 0.70f, 0.64f}, {0.52f, 0.43f, 0.38f}};

    public DiverseVillagerRenderer(EntityRendererProvider.Context context) {
        super(context);
    }

    @Override
    public ResourceLocation getTextureLocation(Villager v) {
        int tone = Client.tones.getOrDefault(v.getId(), (Math.floorMod(v.getUUID().hashCode(), 1000) == 0 ? 2 : 0));
        if (tone == 0) return BASE;
        return TONES.computeIfAbsent(tone, DiverseVillagerRenderer::make);
    }

    private static ResourceLocation make(int tone) {
        Minecraft mc = Minecraft.getInstance();
        try (InputStream in = mc.getResourceManager().open(BASE)) {
            NativeImage img = NativeImage.read(in);
            float[] m = SKIN[tone - 1];
            for (int x = 0; x < img.getWidth(); x++) {
                for (int y = 0; y < img.getHeight(); y++) {
                    int c = img.getPixelRGBA(x, y);
                    int r = c & 255, g = c >> 8 & 255, b = c >> 16 & 255;
                    // только пиксели кожи, одежда и глаза не меняются
                    if (r > 120 && r - g > 25 && g >= b) {
                        img.setPixelRGBA(x, y, (c & 0xFF000000) | (int) (b * m[2]) << 16
                            | (int) (g * m[1]) << 8 | (int) (r * m[0]));
                    }
                }
            }
            ResourceLocation id = PotatoMod.id("villager_tone_" + tone);
            mc.getTextureManager().register(id, new DynamicTexture(img));
            return id;
        } catch (IOException e) {
            return BASE;
        }
    }
}
EOF

cat > src/main/java/potatosword/Spidey.java << 'EOF'
package potatosword;

import net.fabricmc.fabric.api.entity.event.v1.ServerPlayerEvents;
import net.fabricmc.fabric.api.event.lifecycle.v1.ServerTickEvents;
import net.fabricmc.fabric.api.object.builder.v1.entity.FabricDefaultAttributeRegistry;
import net.minecraft.core.BlockPos;
import net.minecraft.core.Registry;
import net.minecraft.core.registries.BuiltInRegistries;
import net.minecraft.network.chat.Component;
import net.minecraft.server.MinecraftServer;
import net.minecraft.server.level.ServerLevel;
import net.minecraft.server.level.ServerPlayer;
import net.minecraft.world.InteractionHand;
import net.minecraft.world.InteractionResult;
import net.minecraft.world.entity.EntityType;
import net.minecraft.world.entity.Mob;
import net.minecraft.world.entity.MobCategory;
import net.minecraft.world.entity.PathfinderMob;
import net.minecraft.world.entity.ai.goal.LookAtPlayerGoal;
import net.minecraft.world.entity.player.Player;
import net.minecraft.world.item.ItemStack;
import net.minecraft.world.item.Items;
import net.minecraft.world.level.ChunkPos;
import net.minecraft.world.level.Level;
import net.minecraft.world.level.levelgen.Heightmap;

public class Spidey extends PathfinderMob {
    static EntityType<Spidey> TYPE;
    static final String QUEST = "potato_quest", DONE = "potato_quest_done", PAID = "potato_quest_paid";

    public Spidey(EntityType<? extends PathfinderMob> type, Level level) {
        super(type, level);
    }

    static void register() {
        TYPE = Registry.register(BuiltInRegistries.ENTITY_TYPE, PotatoMod.id("spidey"),
            EntityType.Builder.<Spidey>of(Spidey::new, MobCategory.MISC)
                .sized(0.6f, 1.8f).eyeHeight(1.62f).clientTrackingRange(10).build("spidey"));
        FabricDefaultAttributeRegistry.register(TYPE, Mob.createMobAttributes());
        ServerTickEvents.END_SERVER_TICK.register(Spidey::keepAtSpawn);
        // квест не теряется после смерти
        ServerPlayerEvents.COPY_FROM.register((oldPlayer, newPlayer, alive) -> {
            for (String tag : new String[] {QUEST, DONE, PAID}) {
                if (oldPlayer.getTags().contains(tag)) newPlayer.addTag(tag);
            }
        });
    }

    static void keepAtSpawn(MinecraftServer server) {
        if (server.getTickCount() % 100 != 0) return;
        // уже вознёсся - больше не появляется
        if (server.getScoreboard().getObjective("potato_gone") != null) return;
        ServerLevel level = server.overworld();
        BlockPos spawn = level.getSharedSpawnPos().offset(2, 0, 2);
        if (!level.isPositionEntityTicking(spawn) || !level.areEntitiesLoaded(ChunkPos.asLong(spawn))) return;
        if (!level.getEntities(TYPE, e -> e.isAlive()).isEmpty()) return;
        Spidey s = TYPE.create(level);
        if (s == null) return;
        int y = level.getHeight(Heightmap.Types.MOTION_BLOCKING_NO_LEAVES, spawn.getX(), spawn.getZ());
        s.moveTo(spawn.getX() + 0.5, y, spawn.getZ() + 0.5, 0, 0);
        s.setCustomName(Component.literal("Человек-паук"));
        s.setCustomNameVisible(true);
        s.setInvulnerable(true);
        s.setPersistenceRequired();
        level.addFreshEntity(s);
    }

    @Override
    protected void registerGoals() {
        goalSelector.addGoal(1, new LookAtPlayerGoal(this, Player.class, 10f));
    }

    @Override
    public boolean isPushable() { return false; }

    private int ascend;

    @Override
    public void tick() {
        super.tick();
        if (!(level() instanceof ServerLevel level) || !getTags().contains("potato_ascend")) return;
        setNoGravity(true);
        noPhysics = true;
        setDeltaMovement(0, 0.2, 0);
        hurtMarked = true;
        level.sendParticles(net.minecraft.core.particles.ParticleTypes.END_ROD,
            getX(), getY() + 1, getZ(), 6, 0.5, 0.8, 0.5, 0.02);
        // кольцо-нимб над головой
        for (int i = 0; i < 12; i++) {
            double a = i * Math.PI / 6;
            level.sendParticles(net.minecraft.core.particles.ParticleTypes.WAX_ON,
                getX() + Math.cos(a) * 0.5, getY() + 2.3, getZ() + Math.sin(a) * 0.5, 1, 0, 0, 0, 0);
        }
        if (++ascend >= 160) {
            level.sendParticles(net.minecraft.core.particles.ParticleTypes.FLASH, getX(), getY() + 1, getZ(), 1, 0, 0, 0, 0);
            discard();
        }
    }

    @Override
    protected InteractionResult mobInteract(Player player, InteractionHand hand) {
        if (hand == InteractionHand.MAIN_HAND && player instanceof ServerPlayer p) talk(p);
        return InteractionResult.sidedSuccess(level().isClientSide);
    }

    private void talk(ServerPlayer p) {
        if (getTags().contains("potato_ascend")) return;
        if (p.getTags().contains(PAID)) {
            say(p, "Мир спасён. Спасибо, дружище!");
        } else if (p.getTags().contains(DONE)) {
            p.addTag(PAID);
            say(p, "Ты одолел Колобка! Хаос закончился. Держи награду.");
            p.getInventory().placeItemBackInInventory(new ItemStack(Items.DIAMOND, 16));
            p.getInventory().placeItemBackInInventory(new ItemStack(Items.ENCHANTED_GOLDEN_APPLE, 2));
            // остальные участники квеста тоже получают награду, пока он не улетел
            for (ServerPlayer other : p.server.getPlayerList().getPlayers()) {
                if (other.getTags().contains(DONE) && other.addTag(PAID)) {
                    other.getInventory().placeItemBackInInventory(new ItemStack(Items.DIAMOND, 16));
                    other.getInventory().placeItemBackInInventory(new ItemStack(Items.ENCHANTED_GOLDEN_APPLE, 2));
                }
            }
            say(p, "Моя миссия выполнена... Мне пора.");
            addTag("potato_ascend");
            playSound(net.minecraft.sounds.SoundEvents.BEACON_ACTIVATE, 2f, 1.5f);
            p.server.getCommands().performPrefixedCommand(
                p.server.createCommandSourceStack().withSuppressedOutput(),
                "scoreboard objectives add potato_gone dummy");
        } else if (p.getTags().contains(QUEST)) {
            say(p, "Колобок всё ещё в Энде. Найди крепость, открой портал и сначала ломай кристаллы!");
        } else {
            p.addTag(QUEST);
            say(p, "Бро, беда! Король Колобок захватил Энд, из-за него в мире хаос.");
            say(p, "КВЕСТ: одолей Колобка!");
        }
    }

    private static void say(ServerPlayer p, String text) {
        p.sendSystemMessage(Component.literal("<Человек-паук> " + text));
    }

    static void kingDefeated(MinecraftServer server) {
        for (ServerPlayer p : server.getPlayerList().getPlayers()) {
            if (p.getTags().contains(QUEST) && p.addTag(DONE)) {
                p.sendSystemMessage(Component.literal("Квест выполнен! Вернись к Человеку-пауку на спавн."));
            }
        }
    }
}
EOF

cat > src/main/java/potatosword/SpideyRenderer.java << 'EOF'
package potatosword;

import net.minecraft.client.model.PlayerModel;
import net.minecraft.client.model.geom.ModelLayers;
import net.minecraft.client.renderer.entity.EntityRendererProvider;
import net.minecraft.client.renderer.entity.HumanoidMobRenderer;
import net.minecraft.resources.ResourceLocation;

public class SpideyRenderer extends HumanoidMobRenderer<Spidey, PlayerModel<Spidey>> {
    private static final ResourceLocation SKIN = PotatoMod.id("textures/entity/spidey.png");

    public SpideyRenderer(EntityRendererProvider.Context context) {
        super(context, new PlayerModel<>(context.bakeLayer(ModelLayers.PLAYER), false), 0.5f);
    }

    @Override
    public ResourceLocation getTextureLocation(Spidey entity) {
        return SKIN;
    }
}
EOF

cat > src/main/java/potatosword/Kolobok.java << 'EOF'
package potatosword;

import net.minecraft.core.particles.ParticleTypes;
import net.minecraft.server.level.ServerLevel;
import net.minecraft.sounds.SoundEvents;
import net.minecraft.sounds.SoundSource;
import net.minecraft.world.entity.boss.enderdragon.EndCrystal;
import net.minecraft.world.phys.Vec3;
import net.minecraft.network.chat.Component;
import net.minecraft.server.level.ServerBossEvent;
import net.minecraft.server.level.ServerPlayer;
import net.minecraft.world.BossEvent;
import net.minecraft.world.damagesource.DamageSource;
import net.minecraft.world.entity.Entity;
import net.minecraft.world.entity.EntityType;
import net.minecraft.world.entity.ai.attributes.Attributes;
import net.minecraft.world.entity.monster.Slime;
import net.minecraft.world.entity.player.Player;
import net.minecraft.world.entity.projectile.Snowball;
import net.minecraft.world.item.ItemStack;
import net.minecraft.world.level.Level;
import net.minecraft.world.phys.EntityHitResult;

public class Kolobok extends Slime {
    private final ServerBossEvent bar = new ServerBossEvent(Component.literal("Колобок"),
        BossEvent.BossBarColor.YELLOW, BossEvent.BossBarOverlay.PROGRESS);
    private boolean slam;
    private int rollTicks, ringTicks, attack;
    private boolean stomp;
    private Vec3 ringCenter, rollDir;

    public boolean king() {
        return getTags().contains(King.TAG);
    }

    public Kolobok(EntityType<? extends Slime> type, Level level) {
        super(type, level);
    }

    public boolean angry() {
        return getHealth() < getMaxHealth() / 2;
    }

    @Override
    public void setSize(int size, boolean reset) {
        super.setSize(size, reset);
        if (size >= 6) {
            getAttribute(Attributes.MAX_HEALTH).setBaseValue(200);
            if (reset) setHealth(200);
        }
    }

    @Override
    protected void customServerAiStep() {
        super.customServerAiStep();
        if (getSize() < 6) return;
        if (king()) {
            kingStep((ServerLevel) level());
            return;
        }
        bar.setProgress(getHealth() / getMaxHealth());
        if (angry()) bar.setColor(BossEvent.BossBarColor.RED);
        if (tickCount % (angry() ? 70 : 120) == 0) {
            setDeltaMovement(getDeltaMovement().x, 1.0, getDeltaMovement().z);
            hurtMarked = true;
            slam = true;
            say("Колобок: я от дедушки ушёл и тебя достану!");
        } else if (slam && onGround() && getDeltaMovement().y <= 0) {
            slam = false;
            for (Player p : level().players()) {
                if (distanceTo(p) > 8 || !p.onGround()) continue;
                p.hurt(damageSources().mobAttack(this), 6.0f);
                p.knockback(1.5, getX() - p.getX(), getZ() - p.getZ());
                p.hurtMarked = true;
            }
        }
        if (tickCount % (angry() ? 30 : 60) == 0) throwPie();
    }

    private Player victim() {
        Player best = null;
        for (Player p : level().players()) {
            if (p.isCreative() || p.isSpectator() || !p.isAlive() || distanceTo(p) > 100) continue;
            if (best == null || distanceTo(p) < distanceTo(best)) best = p;
        }
        return best;
    }
    
    private void hit(Player p, float damage, double power) {
        p.hurt(damageSources().mobAttack(this), damage);
        p.knockback(power, getX() - p.getX(), getZ() - p.getZ());
        p.hurtMarked = true;
    }
    
    private void kingStep(ServerLevel level) {
        ServerBossEvent dragon = King.dragonBar(level);
        ServerBossEvent shown = dragon != null ? dragon : bar;
        shown.setName(Component.literal(angry() ? "Подгоревший Король Колобок" : "Король Колобок"));
        shown.setColor(angry() ? BossEvent.BossBarColor.RED : BossEvent.BossBarColor.YELLOW);
        shown.setProgress(getHealth() / getMaxHealth());
        // не даём упасть в бездну
        if (level.dimension() == Level.END && (getY() < 30 || getX() * getX() + getZ() * getZ() > 80 * 80)) {
            teleportTo(0.5, 90, 0.5);
            setDeltaMovement(Vec3.ZERO);
        }
        // уникальная фишка: кристаллы Энда лечат, сначала ломай их
        if (tickCount % 10 == 0) {
            var crystals = level.getEntitiesOfClass(EndCrystal.class, getBoundingBox().inflate(70));
            if (!crystals.isEmpty() && getHealth() < getMaxHealth()) {
                EndCrystal c = crystals.get(0);
                heal(2f);
                Vec3 line = position().add(0, 2, 0).subtract(c.position());
                for (int i = 0; i < 30; i++) {
                    Vec3 v = c.position().add(line.scale(i / 30.0));
                    level.sendParticles(ParticleTypes.HAPPY_VILLAGER, v.x, v.y + 1, v.z, 1, 0, 0, 0, 0);
                }
            }
        }
        Player target = victim();
        if (rollTicks > 0) {
            rollTicks--;
            setDeltaMovement(rollDir.x, getDeltaMovement().y, rollDir.z);
            hurtMarked = true;
            level.sendParticles(ParticleTypes.CLOUD, getX(), getY(), getZ(), 6, 1.5, 0.1, 1.5, 0);
            for (Player p : level.players()) {
                if (!p.isCreative() && !p.isSpectator() && getBoundingBox().inflate(0.5).intersects(p.getBoundingBox())) hit(p, 9f, 2.5);
            }
        }
        if (ringTicks > 0) {
            double radius = (40 - --ringTicks) * 0.6;
            for (int i = 0; i < 60; i++) {
                double a = i * Math.PI / 30;
                level.sendParticles(ParticleTypes.FLAME, ringCenter.x + Math.cos(a) * radius, ringCenter.y + 0.2,
                    ringCenter.z + Math.sin(a) * radius, 1, 0, 0.1, 0, 0);
            }
            for (Player p : level.players()) {
                double d = Math.hypot(p.getX() - ringCenter.x, p.getZ() - ringCenter.z);
                if (p.onGround() && !p.isCreative() && !p.isSpectator() && Math.abs(d - radius) < 0.7) {
                    p.hurt(damageSources().mobAttack(this), 5f);
                    p.igniteForSeconds(3);
                }
            }
        }
        if (stomp && onGround() && getDeltaMovement().y <= 0) {
            stomp = false;
            level.sendParticles(ParticleTypes.EXPLOSION_EMITTER, getX(), getY(), getZ(), 3, 2, 0, 2, 0);
            level.playSound(null, blockPosition(), SoundEvents.GENERIC_EXPLODE.value(), SoundSource.HOSTILE, 2f, 0.7f);
            for (Player p : level.players()) {
                if (!p.isCreative() && !p.isSpectator() && distanceTo(p) < 10 && p.onGround()) hit(p, 10f, 2.0);
            }
        }
        if (target == null || tickCount % (angry() ? 60 : 100) != 0) return;
        Vec3 to = target.position().subtract(position());
        Vec3 flat = to.multiply(1, 0, 1).normalize();
        switch (attack++ % 5) {
            case 0 -> {
                say("Перекат! Уйди с дороги!");
                rollDir = flat.scale(angry() ? 1.3 : 1.0);
                rollTicks = 25;
            }
            case 1 -> {
                say("Пирожковый дождь!");
                for (int i = 0; i < (angry() ? 40 : 20); i++) {
                    Snowball ball = new Snowball(level, this) {
                        @Override
                        protected void onHitEntity(EntityHitResult hit) {
                            if (hit.getEntity() instanceof Player) hit.getEntity().hurt(damageSources().thrown(this, getOwner()), 4.0f);
                        }
                    };
                    ball.setItem(new ItemStack(Extras.pie));
                    ball.setPos(target.getX() + random.nextInt(13) - 6, target.getY() + 14 + random.nextInt(8),
                        target.getZ() + random.nextInt(13) - 6);
                    level.addFreshEntity(ball);
                }
            }
            case 2 -> {
                say("Жар из печи! ПРЫГАЙ!");
                ringCenter = position();
                ringTicks = 40;
            }
            case 3 -> {
                say("Колобята, ко мне!");
                for (int i = 0; i < 3; i++) {
                    Kolobok small = Extras.KOLOBOK.create(level);
                    if (small == null) continue;
                    small.setSize(2, true);
                    small.addTag(Control.TAG);
                    small.moveTo(getX() + random.nextInt(7) - 3, getY() + 1, getZ() + random.nextInt(7) - 3, 0, 0);
                    level.addFreshEntity(small);
                }
            }
            default -> {
                say("Сейчас раздавлю!");
                double dist = Math.hypot(to.x, to.z);
                setDeltaMovement(flat.x * Math.min(2.0, dist / 14), 1.4, flat.z * Math.min(2.0, dist / 14));
                hurtMarked = true;
                stomp = true;
            }
        }
    }
    
    @Override
    public boolean causeFallDamage(float distance, float multiplier, DamageSource source) {
        return false;
    }
    
    private void throwPie() {
        Player target = level().getNearestPlayer(this, 24);
        if (target == null || target.isCreative() || target.isSpectator()) return;
        Snowball ball = new Snowball(level(), this) {
            @Override
            protected void onHitEntity(EntityHitResult hit) {
                hit.getEntity().hurt(damageSources().thrown(this, getOwner()), 4.0f);
            }
        };
        ball.setItem(new ItemStack(Extras.pie));
        ball.shoot(target.getX() - getX(), target.getEyeY() - ball.getY() + distanceTo(target) * 0.1,
            target.getZ() - getZ(), 1.3f, 3.0f);
        level().addFreshEntity(ball);
    }

    private void say(String text) {
        for (ServerPlayer p : ((ServerLevel) level()).players()) p.displayClientMessage(Component.literal(text), true);
    }

    @Override
    public void startSeenByPlayer(ServerPlayer player) {
        super.startSeenByPlayer(player);
        if (getSize() >= 6 && !(king() && King.dragonBar(player.serverLevel()) != null)) bar.addPlayer(player);
    }

    @Override
    public void stopSeenByPlayer(ServerPlayer player) {
        super.stopSeenByPlayer(player);
        bar.removePlayer(player);
    }

    @Override
    public void die(DamageSource source) {
        if (!level().isClientSide && getSize() >= 6) spawnAtLocation(new ItemStack(net.minecraft.world.item.Items.DIAMOND, 5));
        if (level() instanceof ServerLevel sl && king()) {
            King.defeated(sl);
            Spidey.kingDefeated(sl.getServer());
        }
        super.die(source);
    }

    @Override
    public void remove(Entity.RemovalReason reason) {
        bar.removeAllPlayers();
        super.remove(reason);
    }
}
EOF

cat > src/main/java/potatosword/KolobokRenderer.java << 'EOF'
package potatosword;

import com.mojang.blaze3d.vertex.PoseStack;
import net.minecraft.client.model.SlimeModel;
import net.minecraft.client.model.geom.ModelLayers;
import net.minecraft.client.renderer.entity.EntityRendererProvider;
import net.minecraft.client.renderer.entity.MobRenderer;
import net.minecraft.resources.ResourceLocation;
import net.minecraft.util.Mth;

public class KolobokRenderer extends MobRenderer<Kolobok, SlimeModel<Kolobok>> {
    private static final ResourceLocation KIND = PotatoMod.id("textures/entity/kolobok.png");
    private static final ResourceLocation ANGRY = PotatoMod.id("textures/entity/kolobok_angry.png");

    public KolobokRenderer(EntityRendererProvider.Context context) {
        super(context, new SlimeModel<>(context.bakeLayer(ModelLayers.SLIME_OUTER)), 0.25f);
    }

    @Override
    protected void scale(Kolobok k, PoseStack pose, float partial) {
        float size = k.getSize();
        float squish = Mth.lerp(partial, k.oSquish, k.squish) / (size * 0.5f + 1);
        float wide = 1 / (squish + 1);
        this.shadowRadius = 0.25f * size;
        pose.scale(wide * size, size / wide, wide * size);
    }

    @Override
    public ResourceLocation getTextureLocation(Kolobok k) {
        return k.angry() ? ANGRY : KIND;
    }
}
EOF

cat > src/main/java/potatosword/Control.java << 'EOF'

package potatosword;

import com.mojang.brigadier.arguments.IntegerArgumentType;
import com.mojang.brigadier.builder.LiteralArgumentBuilder;
import java.util.*;
import java.util.function.Consumer;
import net.fabricmc.fabric.api.command.v2.CommandRegistrationCallback;
import net.fabricmc.fabric.api.event.lifecycle.v1.ServerLifecycleEvents;
import net.fabricmc.fabric.api.event.lifecycle.v1.ServerTickEvents;
import net.fabricmc.fabric.api.networking.v1.PayloadTypeRegistry;
import net.fabricmc.fabric.api.networking.v1.ServerPlayNetworking;
import net.minecraft.commands.CommandSourceStack;
import net.minecraft.commands.Commands;
import net.minecraft.network.chat.Component;
import net.minecraft.network.protocol.game.ClientboundSetTitleTextPacket;
import net.minecraft.server.MinecraftServer;
import net.minecraft.server.level.ServerLevel;
import net.minecraft.server.level.ServerPlayer;
import net.minecraft.sounds.SoundEvents;
import net.minecraft.world.effect.MobEffectInstance;
import net.minecraft.world.effect.MobEffects;
import net.minecraft.world.entity.Entity;
import net.minecraft.world.entity.EntityType;
import net.minecraft.world.entity.Mob;
import net.minecraft.world.entity.item.ItemEntity;
import net.minecraft.world.item.Item;
import net.minecraft.world.item.ItemStack;
import net.minecraft.world.item.Items;

public class Control {
    static final int SYNC = 0, PLAY = 1, SKIP = 2, STOP = 3, CARD = 4, DEATH = 5, EGGS = 6, EGGS_DONE = 7, PAINT = 8, TONE = 9, FACES = 10, OFFICE = 11, OFFICE_PC = 12, OFFICE_PC_DONE = 13;
    static final Set<UUID> waitingEggs = new HashSet<>();
    static final double PEREKRUT_STEPS = 10000; // 1 шаг = 1 блок пешком
    static final Map<UUID, Double> steps = new HashMap<>();
    static final Map<UUID, Vec> lastPos = new HashMap<>();

    record Vec(double x, double z) {}
    static final int CLIP_SECONDS = 10;
    static final String TAG = "potato_temp";
    static final String SOVA = "potato_sova";
    static final Random R = new Random();

    static boolean running, hud, autoTok;
    static int every, left, clips, ticks, last;

    static void reset() {
        running = true;
        hud = true;
        autoTok = true;
        every = 180;
        left = every;
        last = -1;
        clips = 5;
        Extras.sick.clear();
        steps.clear();
        lastPos.clear();
    }

    static String time(int seconds) {
        return String.format("%d:%02d", seconds / 60, seconds % 60);
    }

    static void register() {
        reset();
        PayloadTypeRegistry.playS2C().register(TokPayload.TYPE, TokPayload.CODEC);
        PayloadTypeRegistry.playC2S().register(TokPayload.TYPE, TokPayload.CODEC);
        net.fabricmc.fabric.api.networking.v1.EntityTrackingEvents.START_TRACKING.register((entity, player) -> {
            if (entity instanceof net.minecraft.world.entity.npc.Villager) {
                send(player, new TokPayload(TONE, entity.getId(), tone(entity), 0));
            }
        });
        ServerPlayNetworking.registerGlobalReceiver(TokPayload.TYPE, (payload, context) -> {
            ServerPlayer p = context.player();
            if (payload.action() == OFFICE_PC_DONE) {
                Office.reportDone(p);
            } else if (payload.action() == PAINT) {
                paint(p);
            } else if (payload.action() == EGGS_DONE && waitingEggs.remove(p.getUUID())) {
                p.addEffect(new MobEffectInstance(MobEffects.CONFUSION, 600, 0));
                p.addEffect(new MobEffectInstance(MobEffects.MOVEMENT_SPEED, 600, 1));
            }
        });
        ServerLifecycleEvents.SERVER_STARTING.register(server -> reset());
        ServerTickEvents.END_SERVER_TICK.register(Control::tick);
        CommandRegistrationCallback.EVENT.register((dispatcher, access, env) -> dispatcher.register(commands()));
    }

    static void tick(MinecraftServer server) {
        for (ServerPlayer p : server.getPlayerList().getPlayers()) {
            Extras.Sickness s = Extras.sick.get(p.getUUID());
            if (s != null) Extras.suffer(p, s);
        }
        for (ServerPlayer p : List.copyOf(server.getPlayerList().getPlayers())) {
            Vec now = new Vec(p.getX(), p.getZ());
            Vec old = lastPos.put(p.getUUID(), now);
            boolean walking = old != null && !old.equals(now) && p.onGround() && !p.isPassenger()
                && p.isAlive() && !p.isSpectator();
            if (walking) {
                double moved = Math.hypot(now.x() - old.x(), now.z() - old.z());
                // большие прыжки это телепорт, а не шаги
                if (moved < 1.5 && steps.merge(p.getUUID(), moved, Double::sum) >= PEREKRUT_STEPS) {
                    steps.remove(p.getUUID());
                    perekrut(p);
                }
            }
        }
        if (++ticks % 20 != 0) return;
        // сова прыгает на скакалке раз в секунду
        for (ServerLevel level : server.getAllLevels()) {
            for (Entity e : level.getAllEntities()) {
                if (e.getTags().contains(SOVA) && e.onGround()) {
                    e.setDeltaMovement(0, 0.55, 0);
                    e.hurtMarked = true;
                }
            }
        }
        List<ServerPlayer> players = server.getPlayerList().getPlayers();
        if (players.isEmpty()) return;
        if (running && !Office.active() && --left <= 0) {
            event(players);
            left = every;
        }
        int flags = (running ? 1 : 0) | (hud ? 2 : 0);
        for (ServerPlayer p : players) send(p, new TokPayload(SYNC, left, 0, flags));
    }

    static void perekrut(ServerPlayer p) {
        if (!p.isAlive()) return;
        send(p, new TokPayload(DEATH, 0, 0, 0));
        title(p, "ПЕРЕКРУТ ЯИЧКА");
        p.server.getPlayerList().broadcastSystemMessage(Component.literal(
            p.getGameProfile().getName() + " умер: перекрут яичка"), false);
        p.displayClientMessage(Component.literal(
            "В жизни: при резкой боли в яичке сразу скажи взрослым и вызывай скорую (103 / 112)"), false);
        p.kill();
    }

    // один таймер: каждый раз случайный эвент, не тот же, что в прошлый раз
    static void event(List<ServerPlayer> players) {
        int kind;
        do {
            // веса: тикток, болезнь, мем, палочка, яйца(СДВГ), патриот, концерт, офис
            int[] weight = {20, 20, 20, 20, 3, 9, 20, 9};
            int roll = R.nextInt(121);
            kind = 0;
            while (roll >= weight[kind]) roll -= weight[kind++];
        } while (kind == last || (kind == 0 && !autoTok));
        last = kind;
        if (kind == 0) players.forEach(Control::startTok);
        else if (kind == 1) players.forEach(Extras::infect);
        else if (kind == 2) meme(players);
        else if (kind == 3) players.forEach(Control::giveWand);
        else if (kind == 5) Patriot.event(players);
        else if (kind == 6) Concert.start(players);
        else if (kind == 7) players.forEach(Office::start);
        else players.forEach(Control::eggs);
    }

    // X: перекрасить овцу или переодеть жителя рядом
    static void paint(ServerPlayer p) {
        ServerLevel level = p.serverLevel();
        Mob near = null;
        for (Mob m : level.getEntitiesOfClass(Mob.class, p.getBoundingBox().inflate(4))) {
            boolean ok = m instanceof net.minecraft.world.entity.animal.Sheep
                || m instanceof net.minecraft.world.entity.npc.Villager;
            if (ok && m.isAlive() && (near == null || p.distanceTo(m) < p.distanceTo(near))) near = m;
        }
        if (near == null) return;
        if (near instanceof net.minecraft.world.entity.animal.Sheep sheep) {
            sheep.setColor(net.minecraft.world.item.DyeColor.BLACK);
        } else if (near instanceof net.minecraft.world.entity.npc.Villager v) {
            if (p.isShiftKeyDown()) {
                // Shift + X меняет наряд
                var list = net.minecraft.core.registries.BuiltInRegistries.VILLAGER_PROFESSION.stream().toList();
                v.setVillagerData(v.getVillagerData().setProfession(list.get(R.nextInt(list.size()))));
            } else {
                // X: светлый становится тёмным, тёмный светлым
                int tone = tone(v) == 0 ? 2 : 0;
                v.removeTag("potato_tone_0");
                v.removeTag("potato_tone_2");
                v.addTag("potato_tone_" + tone);
                for (ServerPlayer other : level.players()) send(other, new TokPayload(TONE, v.getId(), tone, 0));
            }
        }
        level.sendParticles(net.minecraft.core.particles.ParticleTypes.POOF,
            near.getX(), near.getY() + 1, near.getZ(), 20, 0.4, 0.6, 0.4, 0.02);
    }

    static int tone(Entity v) {
        if (v.getTags().contains("potato_tone_0")) return 0;
        if (v.getTags().contains("potato_tone_2")) return 2;
        return (Math.floorMod(v.getUUID().hashCode(), 1000) == 0 ? 2 : 0);
    }

    static void eggs(ServerPlayer p) {
        waitingEggs.add(p.getUUID());
        p.addEffect(new MobEffectInstance(MobEffects.DAMAGE_RESISTANCE, 260, 4, false, false));
        send(p, new TokPayload(EGGS, 0, 0, 0));
    }

    static void giveWand(ServerPlayer p) {
        ItemStack wand = new ItemStack(Extras.wands[R.nextInt(Extras.wands.length)]);
        title(p, "ВЫПАЛА ПАЛОЧКА!");
        if (!p.getInventory().add(wand)) p.drop(wand, false);
        Extras.sound(p, SoundEvents.PLAYER_LEVELUP);
    }

    static void send(ServerPlayer p, TokPayload payload) {
        if (ServerPlayNetworking.canSend(p, TokPayload.TYPE)) ServerPlayNetworking.send(p, payload);
    }

    static void startTok(ServerPlayer p) {
        send(p, new TokPayload(PLAY, clips, CLIP_SECONDS, 0));
        // защита, чтобы никто не умер, пока смотрит
        p.addEffect(new MobEffectInstance(MobEffects.DAMAGE_RESISTANCE, clips * CLIP_SECONDS * 20, 4, false, false));
    }

    static void stopTok(ServerPlayer p) {
        send(p, new TokPayload(STOP, 0, 0, 0));
        p.removeEffect(MobEffects.DAMAGE_RESISTANCE);
    }

    static void title(ServerPlayer p, String text) {
        p.connection.send(new ClientboundSetTitleTextPacket(Component.literal(text)));
    }

    static void meme(List<ServerPlayer> players) {
        int kind = R.nextInt(13);
        for (ServerPlayer p : players) meme(p, kind);
    }

    static void meme(ServerPlayer p, int kind) {
        ServerLevel level = p.serverLevel();
        switch (kind) {
            case 0 -> {
                title(p, "КАРТОФЕЛЬНЫЙ ДОЖДЬ");
                for (int i = 0; i < 40; i++) {
                    ItemEntity potato = new ItemEntity(level, p.getX() + R.nextInt(11) - 5, p.getY() + 8 + R.nextInt(5),
                        p.getZ() + R.nextInt(11) - 5, new ItemStack(Items.POTATO));
                    potato.addTag(TAG);
                    level.addFreshEntity(potato);
                }
            }
            case 1 -> {
                title(p, "ПРОВЕРКА ИЗ НАЛОГОВОЙ");
                spawn(p, EntityType.CAT, "Инспектор Барсик", 3);
            }
            case 2 -> {
                title(p, "КУРИНЫЙ МИТИНГ");
                for (int i = 0; i < 12; i++) spawn(p, EntityType.CHICKEN, "Требуем зерна!", 5);
            }
            case 3 -> {
                title(p, "ГРАВИТАЦИЯ УШЛА НА ОБЕД");
                p.addEffect(new MobEffectInstance(MobEffects.JUMP, 300, 4));
                p.addEffect(new MobEffectInstance(MobEffects.SLOW_FALLING, 400, 0));
            }
            case 4 -> {
                title(p, "ДЕДОВСКИЙ ФОРСАЖ");
                p.addEffect(new MobEffectInstance(MobEffects.MOVEMENT_SPEED, 300, 4));
                Extras.sound(p, SoundEvents.GOAT_SCREAMING_AMBIENT);
            }
            case 6 -> Scenes.sova(p);
        case 7 -> Scenes.god(p);
        case 8 -> {
            title(p, "СИКС СЕВЕН!");
            for (int i = 0; i < 67; i++) {
                ItemEntity apple = new ItemEntity(level, p.getX() + R.nextInt(9) - 4, p.getY() + 7 + R.nextInt(4),
                    p.getZ() + R.nextInt(9) - 4, new ItemStack(Items.APPLE));
                apple.addTag(TAG);
                level.addFreshEntity(apple);
            }
        }
        case 9 -> {
            title(p, "ЧЕРЕМША ПРИШЛА");
            spawn(p, EntityType.RABBIT, "Черемша", 3);
        }
        case 10 -> {
            title(p, "БУРМАЛДА!");
            p.addEffect(new MobEffectInstance(MobEffects.CONFUSION, 160, 0));
            Extras.sound(p, SoundEvents.GOAT_SCREAMING_AMBIENT);
        }
        case 11 -> {
            title(p, "МОЖНО. А ЗАЧЕМ?");
            p.addEffect(new MobEffectInstance(MobEffects.MOVEMENT_SLOWDOWN, 120, 1));
            Extras.sound(p, SoundEvents.VILLAGER_NO);
        }
        case 12 -> {
            title(p, "БЭКРУМС");
            p.addEffect(new MobEffectInstance(MobEffects.BLINDNESS, 100, 0));
            p.displayClientMessage(Component.literal("Жёлтые стены... где выход?"), false);
        }

        default -> {
                title(p, "ТЫ ПОТРОГАЛ ТРАВУ?");
                Extras.sound(p, SoundEvents.VILLAGER_NO);
                p.displayClientMessage(Component.literal("Достижение не получено: прогулка на улице"), false);
            }
        }
    }

    static Mob spawn(ServerPlayer p, EntityType<? extends Mob> type, String name, int radius) {
        Mob mob = type.create(p.serverLevel());
        if (mob == null) return null;
        mob.moveTo(p.getX() + R.nextInt(radius * 2 + 1) - radius, p.getY() + 1,
            p.getZ() + R.nextInt(radius * 2 + 1) - radius, 0, 0);
        mob.setCustomName(Component.literal(name));
        mob.addTag(TAG);
        p.serverLevel().addFreshEntity(mob);
        return mob;
    }

    static int remove(MinecraftServer server, boolean onlyKolobok) {
        List<Entity> found = new ArrayList<>();
        for (ServerLevel level : server.getAllLevels()) {
            for (Entity e : level.getAllEntities()) {
                if (e.getType() == Extras.KOLOBOK || (!onlyKolobok && e.getTags().contains(TAG))) found.add(e);
            }
        }
        found.forEach(Entity::discard);
        return found.size();
    }

    static void clearAll(MinecraftServer server) {
        running = false;
        Office.stopAll(server);
        Scenes.stop(server);
        Patriot.stop();
        Concert.stop();
        SheepRevenge.stop(server);
        for (ServerPlayer p : server.getPlayerList().getPlayers()) {
            Extras.cure(p);
            stopTok(p);
            p.removeAllEffects();
        }
        remove(server, false);
    }

    static LiteralArgumentBuilder<CommandSourceStack> run(String name, String reply, Consumer<MinecraftServer> action) {
        return Commands.literal(name).executes(ctx -> {
            action.accept(ctx.getSource().getServer());
            ctx.getSource().sendSuccess(() -> Component.literal(reply), true);
            return 1;
        });
    }

    static LiteralArgumentBuilder<CommandSourceStack> number(String name, int min, int max, Consumer<Integer> action) {
        return Commands.literal(name).then(Commands.argument("value", IntegerArgumentType.integer(min, max)).executes(ctx -> {
            int value = IntegerArgumentType.getInteger(ctx, "value");
            action.accept(value);
            ctx.getSource().sendSuccess(() -> Component.literal(name + " = " + value), true);
            return 1;
        }));
    }

    static void everyone(MinecraftServer server, Consumer<ServerPlayer> action) {
        List.copyOf(server.getPlayerList().getPlayers()).forEach(action);
    }

    static final String HELP = String.join("\n",
        "/potato clear - убрать всё и остановить таймеры",
        "/potato timer start | stop | reset",
        "/potato skip event | tiktok | disease | meme | wand",
        "/potato set <секунды> - раз в сколько секунд эвент",
        "/potato tiktok play | next | stop | on | off",
        "/potato tiktok count <1-30>",
        "/potato cure | sick | meme | give",
        "/potato god | sova | schizo | patriot | concert | sheep | brothers | perekrut | dementia | eggs | king | burp",
        "/potato office | office end",
        "/potato kolobok summon | remove",
        "/potato hud on | off");

    static LiteralArgumentBuilder<CommandSourceStack> commands() {
        return Commands.literal("potato").requires(source -> source.hasPermission(2))
            .then(run("help", HELP, server -> { }))
            .then(run("clear", "Всё убрано. Таймеры остановлены: /potato timer start", Control::clearAll))
            .then(Commands.literal("timer")
                .then(run("start", "Таймеры запущены", s -> running = true))
                .then(run("stop", "Таймеры на паузе", s -> running = false))
                .then(run("reset", "Таймер сброшен", s -> left = every)))
            .then(Commands.literal("skip")
                .then(run("event", "Эвент запущен", s -> { event(s.getPlayerList().getPlayers()); left = every; }))
                .then(run("tiktok", "Тикток пошёл", s -> { everyone(s, Control::startTok); left = every; }))
                .then(run("disease", "Болезнь выдана", s -> { everyone(s, Extras::infect); left = every; }))
                .then(run("meme", "Мем выпущен", s -> { meme(s.getPlayerList().getPlayers()); left = every; }))
                .then(run("wand", "Палочка выдана", s -> { everyone(s, Control::giveWand); left = every; })))
            .then(number("set", 10, 3600, v -> left = every = v))
            .then(Commands.literal("tiktok")
                .then(run("play", "Тикток пошёл", s -> everyone(s, Control::startTok)))
                .then(run("next", "Следующее видео", s -> everyone(s, p -> send(p, new TokPayload(SKIP, 0, 0, 0)))))
                .then(run("stop", "Лента закрыта", s -> everyone(s, Control::stopTok)))
                .then(run("on", "Автотиктоки включены", s -> autoTok = true))
                .then(run("off", "Автотиктоки выключены", s -> { autoTok = false; everyone(s, Control::stopTok); }))
                .then(number("count", 1, 30, v -> clips = v)))
            .then(run("cure", "Все здоровы", s -> everyone(s, Extras::cure)))
            .then(run("sick", "Все заболели", s -> everyone(s, Extras::infect)))
            .then(run("meme", "Мем выпущен", s -> meme(s.getPlayerList().getPlayers())))
            .then(run("schizo", "Шизофрения выдана", s -> everyone(s, p -> { Extras.cure(p); Extras.infect(p, Extras.SCHIZO); })))
            .then(run("dementia", "Все всё забыли", s -> everyone(s, p -> { Extras.cure(p); Extras.infect(p, Extras.DEMENTIA); })))
            .then(run("eggs", "Яйца выданы", s -> everyone(s, Control::eggs)))
            .then(run("burp", "Бэээ", s -> everyone(s, Burp::burp)))
            .then(run("king", "Король Колобок явился", s -> everyone(s, p -> King.summon(p.serverLevel(), p.position().add(12, 3, 0)))))
            .then(run("perekrut", "Не повезло", s -> everyone(s, Control::perekrut)))
            .then(run("god", "Старый бог явился", s -> everyone(s, Scenes::god)))
            .then(run("sova", "Выпала сова", s -> everyone(s, Scenes::sova)))
            .then(run("concert", "Концерт начинается", s -> Concert.start(s.getPlayerList().getPlayers())))
            .then(run("brothers", "Братья вышли", s -> everyone(s, SheepRevenge::sendBrothers)))
            .then(run("sheep", "Овцы мстят", s -> everyone(s, SheepRevenge::force)))
            .then(run("office", "Смена началась", s -> everyone(s, Office::start))
                .then(run("end", "Смена отменена", Office::stopAll)))
            .then(run("patriot", "Патриот прилетел", s -> Patriot.event(s.getPlayerList().getPlayers())))
            .then(run("give", "Предметы выданы", s -> everyone(s, p -> {
                for (Item item : Extras.all()) p.getInventory().add(new ItemStack(item));
            })))
            .then(Commands.literal("kolobok")
                .then(run("summon", "Колобок вышел на охоту",
                    s -> everyone(s, p -> Extras.summon(p.serverLevel(), p))))
                .then(run("remove", "Колобки укатились", s -> remove(s, true))))
            .then(Commands.literal("hud")
                .then(run("on", "Таймеры показаны", s -> hud = true))
                .then(run("off", "Таймеры скрыты", s -> hud = false)));
    }
}
EOF

cat > src/main/java/potatosword/TokPayload.java << 'EOF'

package potatosword;

import net.minecraft.network.RegistryFriendlyByteBuf;
import net.minecraft.network.codec.ByteBufCodecs;
import net.minecraft.network.codec.StreamCodec;
import net.minecraft.network.protocol.common.custom.CustomPacketPayload;

public record TokPayload(int action, int a, int b, int c) implements CustomPacketPayload {
    public static final CustomPacketPayload.Type<TokPayload> TYPE = new CustomPacketPayload.Type<>(PotatoMod.id("tok"));
    public static final StreamCodec<RegistryFriendlyByteBuf, TokPayload> CODEC = StreamCodec.composite(
        ByteBufCodecs.VAR_INT, TokPayload::action,
        ByteBufCodecs.VAR_INT, TokPayload::a,
        ByteBufCodecs.VAR_INT, TokPayload::b,
        ByteBufCodecs.VAR_INT, TokPayload::c,
        TokPayload::new);

    @Override
    public CustomPacketPayload.Type<? extends CustomPacketPayload> type() {
        return TYPE;
    }
}
EOF

cat > src/main/java/potatosword/Client.java << 'EOF'

package potatosword;

import com.mojang.blaze3d.platform.InputConstants;
import java.util.Random;
import net.fabricmc.api.ClientModInitializer;
import net.fabricmc.fabric.api.client.event.lifecycle.v1.ClientTickEvents;
import net.fabricmc.fabric.api.client.keybinding.v1.KeyBindingHelper;
import net.fabricmc.fabric.api.client.networking.v1.ClientPlayConnectionEvents;
import net.fabricmc.fabric.api.client.networking.v1.ClientPlayNetworking;
import net.fabricmc.fabric.api.client.rendering.v1.EntityRendererRegistry;
import net.fabricmc.fabric.api.client.rendering.v1.HudRenderCallback;
import net.minecraft.client.KeyMapping;
import net.minecraft.client.Minecraft;
import net.minecraft.client.gui.Font;
import net.minecraft.client.gui.GuiGraphics;
import net.minecraft.network.chat.Component;
import net.minecraft.util.FormattedCharSequence;
import org.lwjgl.glfw.GLFW;

public class Client implements ClientModInitializer {
    static final String[] HEROES = {"кот Борис", "дед Валера", "картофель Анатолий", "банан Геннадий",
        "капибара Аркадий", "хомяк Виталик", "холодильник Игорь", "пельмень Эдуард", "голубь Семён",
        "кактус Олег", "тостер Дмитрий", "огурец Валентин", "крипер Василий", "носок Григорий"};
    static final String[] STARTS = {"открыл шаурмичную на Луне", "устроился директором болота",
        "купил танк в рассрочку", "решил стать оперным певцом", "нашёл пульт от вселенной",
        "поступил в академию пирожков", "изобрёл квадратный борщ", "сел не на тот автобус",
        "завёл блог про кирпичи", "стал мэром подъезда", "проснулся великаном", "взял ипотеку на будку"};
    static final String[] TROUBLES = {"но сосед оказался тайным арбузом", "но все деньги съела коза",
        "но налоговая приехала на динозавре", "но интернет ушёл к другому", "но начался дождь из тапков",
        "но его двойник уже всё подписал", "но кот нажал красную кнопку", "но бабушка узнала об этом",
        "но Луна подала в суд", "но борщ обрёл сознание", "но лифт увёз его в средневековье"};
    static final String[] TWISTS = {"Тогда он надел кастрюлю и пошёл разбираться",
        "Он позвал на помощь сорок уток", "Пришлось вызвать пельмень поддержки",
        "Он три дня молча смотрел на чайник", "Он вызвал козу на танцевальную битву",
        "Он притворился табуреткой", "Он написал жалобу самому себе", "Он включил режим турбодеда"};
    static final String[] ENDS = {"Теперь он король всех маршруток.", "Оказалось, это был сон чайника.",
        "С тех пор он боится вторников.", "Коза до сих пор не вернула долг.",
        "Ему поставили памятник из сыра.", "А арбуз всё ещё следит.", "Вторую часть запретили пельмени.",
        "Мораль: не доверяй говорящим тапкам."};
    static final String[] NAMES = {"@neuro_ded", "@skazki_pelmenya", "@boloto.tv", "@kot_producer", "@turbo_babka"};

    static final Random R = new Random();
    static int clipsLeft, clipTicks, clipLength, age;
    static int eventIn, flags;
    static String story = "", tag = "";
    static int cardTicks, deathTicks, sdvgTicks;
    static int faceTicks, faceAge;
    static int officeA, officeB, officeOn;
    static net.minecraft.client.KeyMapping paintKey;
    static final java.util.Map<Integer, Integer> tones = new java.util.HashMap<>();
    static String[] words = new String[0];
    static int art, style, likes;

    static String pick(String[] list) {
        return list[R.nextInt(list.length)];
    }

    // лица мобов и игроков, летающие перед глазами
    static void drawFaces(GuiGraphics g) {
        String[] faces = {"zombie/zombie", "skeleton/skeleton", "creeper/creeper", "player/wide/steve", "player/wide/alex"};
        int[] heights = {64, 32, 32, 64, 64};
        int w = g.guiWidth(), h = g.guiHeight();
        com.mojang.blaze3d.systems.RenderSystem.enableBlend();
        for (int i = 0; i < 7; i++) {
            double t = faceAge * (0.015 + i * 0.004) + i * 2.3;
            int size = (int) (h / 8 + h / 14 * Math.sin(t * 1.7 + i));
            int x = (int) (w / 2 + Math.sin(t * 1.3 + i) * w * 0.42) - size / 2;
            int y = (int) (h / 2 + Math.cos(t * 0.9 + i * 2) * h * 0.38) - size / 2;
            int k = i % faces.length;
            g.setColor(1f, 1f, 1f, 0.35f + 0.3f * (float) Math.abs(Math.sin(t)));
            g.blit(net.minecraft.resources.ResourceLocation.withDefaultNamespace("textures/entity/" + faces[k] + ".png"),
                x, y, size, size, 8f, 8f, 8, 8, 64, heights[k]);
        }
        g.setColor(1f, 1f, 1f, 1f);
    }

    static void nextClip() {
        if (clipsLeft <= 0) {
            stop();
            return;
        }
        clipsLeft--;
        clipTicks = clipLength;
        age = 0;
        String hero = pick(HEROES);
        story = "Однажды " + hero + " " + pick(STARTS) + ", " + pick(TROUBLES) + ". " + pick(TWISTS) + ". " + pick(ENDS);
        words = story.split(" ");
        tag = pick(NAMES);
        art = R.nextInt(6);
        style = R.nextInt(4);
        likes = 1 + R.nextInt(900);
        // голос слышно, если включён экранный диктор (Ctrl+B)
        Minecraft.getInstance().getNarrator().sayNow(Component.literal(story));
    }

    static void stop() {
        clipsLeft = 0;
        clipTicks = 0;
        Minecraft.getInstance().getNarrator().clear();
    }

    @Override
    public void onInitializeClient() {
        EntityRendererRegistry.register(Rescue.HERO, HeroRenderer::new);
        EntityRendererRegistry.register(Office.CLERK, ClerkRenderer::new);
        EntityRendererRegistry.register(Patriot.TYPE, PatriotRenderer::new);
        EntityRendererRegistry.register(Concert.TYPE, ConcertRenderer::new);
        EntityRendererRegistry.register(net.minecraft.world.entity.EntityType.SHEEP, StandingSheepRenderer::new);
        EntityRendererRegistry.register(Extras.KOLOBOK, KolobokRenderer::new);
        EntityRendererRegistry.register(Spidey.TYPE, SpideyRenderer::new);
        EntityRendererRegistry.register(net.minecraft.world.entity.EntityType.VILLAGER, DiverseVillagerRenderer::new);
        KeyMapping skip = KeyBindingHelper.registerKeyBinding(new KeyMapping("key.potatosword.skip",
            InputConstants.Type.KEYSYM, GLFW.GLFW_KEY_K, "itemGroup.potatosword"));

        ClientPlayNetworking.registerGlobalReceiver(TokPayload.TYPE, (p, context) -> {
            if (p.action() == Control.SYNC) {
                eventIn = p.a();
                flags = p.c();
            } else if (p.action() == Control.PLAY) {
                clipsLeft = p.a();
                clipLength = p.b() * 20;
                nextClip();
            } else if (p.action() == Control.OFFICE) {
                officeA = p.a();
                officeB = p.b();
                officeOn = p.c();
            } else if (p.action() == Control.OFFICE_PC) {
                Minecraft.getInstance().setScreen(new OfficePc());
            } else if (p.action() == Control.EGGS) {
                Minecraft.getInstance().setScreen(new EggScreen());
            } else if (p.action() == Control.TONE) {
                tones.put(p.a(), p.b());
            } else if (p.action() == Control.DEATH) {
                deathTicks = 40;
            } else if (p.action() == Control.FACES) {
                faceTicks = p.a();
            } else if (p.action() == Control.CARD) {
                cardTicks = p.a();
            } else if (p.action() == Control.SKIP) {
                if (clipTicks > 0) nextClip();
            } else {
                stop();
            }
        });
        ClientPlayConnectionEvents.DISCONNECT.register((handler, mc) -> {
            stop();
            flags = 0;
            sdvgTicks = 0;
            faceTicks = 0;
            officeOn = 0;
            tones.clear();
        });
        ClientTickEvents.END_CLIENT_TICK.register(mc -> {
            if (cardTicks > 0 && !mc.isPaused()) cardTicks--;
            if (faceTicks > 0 && !mc.isPaused()) { faceTicks--; faceAge++; }
            if (sdvgTicks > 0 && !mc.isPaused()) sdvgTicks--;
            if (deathTicks > 0 && !(mc.screen instanceof net.minecraft.client.gui.screens.DeathScreen)) deathTicks--;
            while (paintKey.consumeClick()) {
                if (mc.player != null) ClientPlayNetworking.send(new TokPayload(Control.PAINT, 0, 0, 0));
            }
            while (skip.consumeClick()) {
                if (clipTicks > 0) nextClip();
            }
            if (clipTicks > 0 && !mc.isPaused()) {
                age++;
                if (--clipTicks == 0) nextClip();
            }
        });
        net.fabricmc.fabric.api.client.screen.v1.ScreenEvents.AFTER_INIT.register((mc, screen, sw, sh) -> {
            if (!(screen instanceof net.minecraft.client.gui.screens.DeathScreen)) return;
            net.fabricmc.fabric.api.client.screen.v1.ScreenEvents.afterRender(screen).register((scr, g, mx, my, delta) -> {
                if (deathTicks <= 0) return;
                int w = g.guiWidth(), h = g.guiHeight();
                big(g, mc.font, Component.literal("ТЫ УМЕР ОТ").getVisualOrderText(), w / 2, h * 68 / 100, 2f, 0xFFFFFF);
                big(g, mc.font, Component.literal("ПЕРЕКРУТА ЯИЧКА").getVisualOrderText(), w / 2, h * 80 / 100,
                    w / 110f, 0xFF2222);
            });
        });
        paintKey = net.fabricmc.fabric.api.client.keybinding.v1.KeyBindingHelper.registerKeyBinding(
            new net.minecraft.client.KeyMapping("Перекрасить / переодеть", org.lwjgl.glfw.GLFW.GLFW_KEY_X, "Potato Sword"));
        HudRenderCallback.EVENT.register((g, delta) -> {
            if (faceTicks > 0) drawFaces(g);
            if (sdvgTicks > 0) {
                int w = g.guiWidth(), h = g.guiHeight();
                double time = (600 - sdvgTicks) * 0.08;
                // радужные волны по земле
                for (int x = 0; x < w; x += 4) {
                    int rgb = java.awt.Color.HSBtoRGB((float) (x / (double) w * 2 + time * 0.15), 0.9f, 1f) & 0xFFFFFF;
                    int top = h * 3 / 5 + (int) (Math.sin(x * 0.03 + time) * h / 12);
                    g.fillGradient(x, top, x + 4, h, rgb, 0x60000000 | rgb);
                }
                g.drawString(Minecraft.getInstance().font, Control.time((sdvgTicks + 19) / 20), w - 36, 6, 0xFFFFFF);
            }
            if (cardTicks > 0) {
                int cw = g.guiWidth() * 3 / 5, ch = cw * 9 / 16;
                int cx = (g.guiWidth() - cw) / 2, cy = (g.guiHeight() - ch) / 2;
                g.fill(cx - 4, cy - 4, cx + cw + 4, cy + ch + 4, 0xFFFFFFFF);
                g.blit(PotatoMod.id("textures/gui/sova.png"), cx, cy, cw, ch, 0f, 0f, 384, 216, 384, 216);
                g.drawCenteredString(Minecraft.getInstance().font, "Тебе выпала сова на скакалке...",
                    g.guiWidth() / 2, cy + ch + 10, 0xFFFF5555);
                return;
            }
            Font font = Minecraft.getInstance().font;
            if (clipTicks > 0) {
                g.pose().pushPose();
                g.pose().translate(0f, 0f, 2000f);
                drawClip(g, font);
                g.pose().popPose();
            } else if (officeOn == 1) {
                drawTasks(g, font);
            } else if ((flags & 2) != 0) {
                drawTimers(g, font);
            }
        });
    }

    static void drawTasks(GuiGraphics g, Font font) {
        int[] have = {officeA % 16, officeA / 16 % 16, officeA / 256, officeB % 2, officeB / 2};
        int[] need = {3, 3, 10, 1, 1};
        String[] names = {"Распечатать", "Уничтожить", "Унитаз вилкой", "Отчёт на компе", "Кофе боссу"};
        g.fill(4, 4, 134, 74, 0xA0000000);
        g.drawString(font, "ДЕЛА НА СМЕНУ", 8, 8, 0xFFFF55);
        for (int i = 0; i < names.length; i++) {
            boolean done = have[i] >= need[i];
            g.drawString(font, (done ? "✔ " : "• ") + names[i] + " " + have[i] + "/" + need[i],
                8, 20 + i * 11, done ? 0x55FF55 : 0xFFFFFF);
        }
    }

    static void drawTimers(GuiGraphics g, Font font) {
        boolean running = (flags & 1) != 0;
        g.fill(4, 4, 98, running ? 19 : 30, 0x90000000);
        g.drawString(font, "Эвент: " + Control.time(eventIn), 8, 8, 0xFFFFFF);
        if (!running) g.drawString(font, "ПАУЗА", 8, 19, 0xFF5555);
    }

    static void big(GuiGraphics g, Font font, FormattedCharSequence text, int x, int y, float scale, int color) {
        g.pose().pushPose();
        g.pose().translate((float) x, (float) y, 0f);
        g.pose().scale(scale, scale, 1f);
        g.drawCenteredString(font, text, 0, 0, color);
        g.pose().popPose();
    }

    static void background(GuiGraphics g, int w, int h) {
        int[] sky = {0xFF12203A, 0xFF2A0F35, 0xFF0F3327, 0xFF3A200F};
        g.fill(0, 0, w, h, sky[style]);
        for (int i = 0; i < 24; i++) {
            int x = Math.floorMod(i * 137 - age * (2 + i % 3), w + 40) - 20;
            int y = Math.floorMod(i * 71 + age * (1 + i % 4), h + 40) - 20;
            int color = 0x60000000 | (0x40C4FF + i * 0x1A2B3C & 0xFFFFFF);
            if (style == 0) g.fill(x, h - 40 - i % 5 * 14, x + 30, h - 32 - i % 5 * 14, 0xFF55AA55); // паркур
            else if (style == 1) g.fill(x, y, x + 4 + i % 9, y + 4 + i % 9, color);                  // конфетти
            else if (style == 2) g.fill(i * w / 24, y, i * w / 24 + 6, y + 30, color);               // дождь
            else g.fill(x, y, x + 24, y + 6, color);                                                 // полоски
        }
        if (style == 0) {
            int jump = (int) (Math.abs(Math.sin(age * 0.25)) * 40);
            g.fill(w / 6, h - 70 - jump, w / 6 + 14, h - 50 - jump, 0xFFFFCC33);
        }
    }

    static void drawClip(GuiGraphics g, Font font) {
        int w = g.guiWidth(), h = g.guiHeight();
        background(g, w, h);

        int ph = h / 2, pw = ph * 2 / 3;
        int bob = (int) (Math.sin(age * 0.2) * 4);
        g.blit(PotatoMod.id("textures/gui/video" + art + ".png"), (w - pw) / 2, h / 8 + bob, pw, ph,
            0f, (age / 5 % 2) * 96f, 64, 96, 64, 192);

        // субтитры по несколько слов, в такт времени ролика
        int chunks = (words.length + 2) / 3;
        int chunk = Math.min(chunks - 1, age * chunks / Math.max(1, clipLength - 20));
        StringBuilder text = new StringBuilder();
        for (int i = chunk * 3; i < Math.min(words.length, chunk * 3 + 3); i++) text.append(words[i]).append(' ');
        float scale = Math.max(1f, Math.min(2.5f, w / 200f));
        int y = h * 2 / 3;
        for (FormattedCharSequence line : font.split(Component.literal(text.toString().trim()), (int) (w * 0.8f / scale))) {
            big(g, font, line, w / 2, y, scale, 0xFFFF55);
            y += (int) (11 * scale);
        }

        g.drawString(font, "♥ " + (likes + age / 10) + "K", w - 60, h / 2, 0xFF5577);
        g.drawString(font, "✉ " + (likes / 7 + 1) + "K", w - 60, h / 2 + 16, 0xFFFFFF);
        g.drawString(font, "➦ " + (likes / 13 + 1) + "K", w - 60, h / 2 + 32, 0xFFFFFF);
        g.drawString(font, tag + "  #нейроистория", 8, h - 28, 0xFFFFFF);
        g.drawString(font, "K - скип | осталось видео: " + clipsLeft, 8, h - 16, 0xAAAAAA);
        g.fill(0, h - 3, w * age / Math.max(1, clipLength), h, 0xFFFFFFFF);
    }
}
EOF

cat > src/main/java/potatosword/PotatoSword.java << 'EOF'
package potatosword;

import net.minecraft.sounds.SoundEvents;
import net.minecraft.sounds.SoundSource;
import net.minecraft.world.InteractionHand;
import net.minecraft.world.InteractionResultHolder;
import net.minecraft.world.entity.player.Player;
import net.minecraft.world.entity.projectile.Snowball;
import net.minecraft.world.item.*;
import net.minecraft.world.level.Level;
import net.minecraft.world.phys.EntityHitResult;

public class PotatoSword extends SwordItem {
    public PotatoSword(Item.Properties properties) {
        super(Tiers.IRON, properties);
    }

    @Override
    public InteractionResultHolder<ItemStack> use(Level level, Player player, InteractionHand hand) {
        ItemStack stack = player.getItemInHand(hand);
        if (!level.isClientSide) {
            Snowball potato = new Snowball(level, player) {
                @Override
                protected void onHitEntity(EntityHitResult hit) {
                    hit.getEntity().hurt(damageSources().thrown(this, getOwner()), 6.0f);
                }
            };
            potato.setItem(new ItemStack(Items.POTATO));
            potato.shootFromRotation(player, player.getXRot(), player.getYRot(), 0.0f, 2.0f, 1.0f);
            level.addFreshEntity(potato);
        }
        level.playSound(null, player.getX(), player.getY(), player.getZ(),
            SoundEvents.SNOWBALL_THROW, SoundSource.PLAYERS, 1.0f, 0.8f);
        player.getCooldowns().addCooldown(this, 10);
        return InteractionResultHolder.sidedSuccess(stack, level.isClientSide);
    }
}
EOF

cat > src/main/java/potatosword/TabletItem.java << 'EOF'
package potatosword;

import java.io.*;
import java.net.*;
import net.minecraft.Util;
import net.minecraft.world.InteractionHand;
import net.minecraft.world.InteractionResultHolder;
import net.minecraft.world.entity.player.Player;
import net.minecraft.world.item.*;
import net.minecraft.world.level.Level;

public class TabletItem extends Item {
    private static ServerSocket server;

    public TabletItem(Item.Properties properties) {
        super(properties);
    }

    @Override
    public InteractionResultHolder<ItemStack> use(Level level, Player player, InteractionHand hand) {
        if (level.isClientSide) {
            try {
                start();
                Util.getPlatform().openUri("http://127.0.0.1:8765/");
            } catch (IOException e) {
                e.printStackTrace();
            }
            player.getCooldowns().addCooldown(this, 40);
        }
        return InteractionResultHolder.sidedSuccess(player.getItemInHand(hand), level.isClientSide);
    }

    private static synchronized void start() throws IOException {
        if (server != null) return;
        byte[] page;
        try (InputStream in = TabletItem.class.getResourceAsStream("/blox.html")) {
            page = in.readAllBytes();
        }
        server = new ServerSocket(8765, 16, InetAddress.getByName("127.0.0.1"));
        Thread thread = new Thread(() -> {
            while (true) {
                try {
                    Socket socket = server.accept();
                    new Thread(() -> send(socket, page)).start();
                } catch (IOException e) {
                    return;
                }
            }
        });
        thread.setDaemon(true);
        thread.start();
    }

    private static void send(Socket socket, byte[] page) {
        try (socket) {
            socket.setSoTimeout(5000);
            BufferedReader in = new BufferedReader(new InputStreamReader(socket.getInputStream()));
            String line;
            while ((line = in.readLine()) != null && !line.isEmpty()) { }
            OutputStream out = socket.getOutputStream();
            out.write(("HTTP/1.1 200 OK\r\nContent-Type: text/html; charset=utf-8\r\nContent-Length: "
                + page.length + "\r\nConnection: close\r\n\r\n").getBytes());
            out.write(page);
            out.flush();
        } catch (IOException ignored) { }
    }
}
EOF

cat > src/main/resources/assets/potatosword/models/item/potato_sword.json << 'EOF'
{"parent": "minecraft:item/handheld", "textures": {"layer0": "potatosword:item/potato_sword"}}
EOF

cat > src/main/resources/assets/potatosword/models/item/wand_levitation.json << 'EOF'
{"gui_light":"front","textures":{"p":"potatosword:item/wand_palette","particle":"potatosword:item/wand_palette"},"elements":[{"from":[6.5,-2,6.5],"to":[9.5,-0.5,9.5],"faces":{"north":{"uv":[0.5,4.5,3.5,7.5],"texture":"#p"},"south":{"uv":[0.5,4.5,3.5,7.5],"texture":"#p"},"east":{"uv":[0.5,4.5,3.5,7.5],"texture":"#p"},"west":{"uv":[0.5,4.5,3.5,7.5],"texture":"#p"},"up":{"uv":[0.5,4.5,3.5,7.5],"texture":"#p"},"down":{"uv":[0.5,4.5,3.5,7.5],"texture":"#p"}}},{"from":[7,-0.5,7],"to":[9,5,9],"faces":{"north":{"uv":[4.5,0.5,7.5,3.5],"texture":"#p"},"south":{"uv":[4.5,0.5,7.5,3.5],"texture":"#p"},"east":{"uv":[4.5,0.5,7.5,3.5],"texture":"#p"},"west":{"uv":[4.5,0.5,7.5,3.5],"texture":"#p"},"up":{"uv":[4.5,0.5,7.5,3.5],"texture":"#p"},"down":{"uv":[4.5,0.5,7.5,3.5],"texture":"#p"}}},{"from":[6.6,5,6.6],"to":[9.4,6,9.4],"faces":{"north":{"uv":[0.5,4.5,3.5,7.5],"texture":"#p"},"south":{"uv":[0.5,4.5,3.5,7.5],"texture":"#p"},"east":{"uv":[0.5,4.5,3.5,7.5],"texture":"#p"},"west":{"uv":[0.5,4.5,3.5,7.5],"texture":"#p"},"up":{"uv":[0.5,4.5,3.5,7.5],"texture":"#p"},"down":{"uv":[0.5,4.5,3.5,7.5],"texture":"#p"}}},{"from":[7.3,6,7.3],"to":[8.7,12,8.7],"faces":{"north":{"uv":[0.5,0.5,3.5,3.5],"texture":"#p"},"south":{"uv":[0.5,0.5,3.5,3.5],"texture":"#p"},"east":{"uv":[0.5,0.5,3.5,3.5],"texture":"#p"},"west":{"uv":[0.5,0.5,3.5,3.5],"texture":"#p"},"up":{"uv":[0.5,0.5,3.5,3.5],"texture":"#p"},"down":{"uv":[0.5,0.5,3.5,3.5],"texture":"#p"}}},{"from":[6.9,12,6.9],"to":[9.1,13,9.1],"faces":{"north":{"uv":[0.5,4.5,3.5,7.5],"texture":"#p"},"south":{"uv":[0.5,4.5,3.5,7.5],"texture":"#p"},"east":{"uv":[0.5,4.5,3.5,7.5],"texture":"#p"},"west":{"uv":[0.5,4.5,3.5,7.5],"texture":"#p"},"up":{"uv":[0.5,4.5,3.5,7.5],"texture":"#p"},"down":{"uv":[0.5,4.5,3.5,7.5],"texture":"#p"}}},{"from":[6.85,1,6.85],"to":[9.15,1.5,9.15],"faces":{"north":{"uv":[0.5,4.5,3.5,7.5],"texture":"#p"},"south":{"uv":[0.5,4.5,3.5,7.5],"texture":"#p"},"east":{"uv":[0.5,4.5,3.5,7.5],"texture":"#p"},"west":{"uv":[0.5,4.5,3.5,7.5],"texture":"#p"},"up":{"uv":[0.5,4.5,3.5,7.5],"texture":"#p"},"down":{"uv":[0.5,4.5,3.5,7.5],"texture":"#p"}}},{"from":[6.85,2.5,6.85],"to":[9.15,3.0,9.15],"faces":{"north":{"uv":[0.5,4.5,3.5,7.5],"texture":"#p"},"south":{"uv":[0.5,4.5,3.5,7.5],"texture":"#p"},"east":{"uv":[0.5,4.5,3.5,7.5],"texture":"#p"},"west":{"uv":[0.5,4.5,3.5,7.5],"texture":"#p"},"up":{"uv":[0.5,4.5,3.5,7.5],"texture":"#p"},"down":{"uv":[0.5,4.5,3.5,7.5],"texture":"#p"}}},{"from":[6.85,4,6.85],"to":[9.15,4.5,9.15],"faces":{"north":{"uv":[0.5,4.5,3.5,7.5],"texture":"#p"},"south":{"uv":[0.5,4.5,3.5,7.5],"texture":"#p"},"east":{"uv":[0.5,4.5,3.5,7.5],"texture":"#p"},"west":{"uv":[0.5,4.5,3.5,7.5],"texture":"#p"},"up":{"uv":[0.5,4.5,3.5,7.5],"texture":"#p"},"down":{"uv":[0.5,4.5,3.5,7.5],"texture":"#p"}}},{"from":[6.7,13.5,6.7],"to":[9.3,17,9.3],"faces":{"north":{"uv":[0.5,4.5,3.5,7.5],"texture":"#p"},"south":{"uv":[0.5,4.5,3.5,7.5],"texture":"#p"},"east":{"uv":[0.5,4.5,3.5,7.5],"texture":"#p"},"west":{"uv":[0.5,4.5,3.5,7.5],"texture":"#p"},"up":{"uv":[0.5,4.5,3.5,7.5],"texture":"#p"},"down":{"uv":[0.5,4.5,3.5,7.5],"texture":"#p"}},"rotation":{"angle":45,"axis":"y","origin":[8,15,8]}},{"from":[7.4,17,7.4],"to":[8.6,18.5,8.6],"faces":{"north":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"south":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"east":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"west":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"up":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"down":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"}}},{"from":[3.5,14,7.7],"to":[6,17,8.3],"faces":{"north":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"south":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"east":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"west":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"up":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"down":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"}}},{"from":[10,14,7.7],"to":[12.5,17,8.3],"faces":{"north":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"south":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"east":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"west":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"up":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"down":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"}}},{"from":[2,16,7.8],"to":[4,18,8.2],"faces":{"north":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"south":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"east":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"west":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"up":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"down":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"}}},{"from":[12,16,7.8],"to":[14,18,8.2],"faces":{"north":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"south":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"east":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"west":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"up":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"down":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"}}}],"display":{"thirdperson_righthand":{"translation":[0,3,1],"scale":[0.75,0.75,0.75]},"thirdperson_lefthand":{"translation":[0,3,1],"scale":[0.75,0.75,0.75]},"firstperson_righthand":{"rotation":[0,-20,8],"translation":[1,3,0],"scale":[0.7,0.7,0.7]},"firstperson_lefthand":{"rotation":[0,20,-8],"translation":[1,3,0],"scale":[0.7,0.7,0.7]},"gui":{"rotation":[0,0,-40],"scale":[0.72,0.72,0.72]},"ground":{"translation":[0,2,0],"scale":[0.5,0.5,0.5]},"fixed":{"rotation":[0,0,-45],"scale":[0.8,0.8,0.8]}}}
EOF


cat > src/main/resources/assets/potatosword/models/item/wand_incendio.json << 'EOF'
{"gui_light":"front","textures":{"p":"potatosword:item/wand_palette","particle":"potatosword:item/wand_palette"},"elements":[{"from":[6.5,-2,6.5],"to":[9.5,-0.5,9.5],"faces":{"north":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"},"south":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"},"east":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"},"west":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"},"up":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"},"down":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"}}},{"from":[7,-0.5,7],"to":[9,5,9],"faces":{"north":{"uv":[8.5,12.5,11.5,15.5],"texture":"#p"},"south":{"uv":[8.5,12.5,11.5,15.5],"texture":"#p"},"east":{"uv":[8.5,12.5,11.5,15.5],"texture":"#p"},"west":{"uv":[8.5,12.5,11.5,15.5],"texture":"#p"},"up":{"uv":[8.5,12.5,11.5,15.5],"texture":"#p"},"down":{"uv":[8.5,12.5,11.5,15.5],"texture":"#p"}}},{"from":[6.6,5,6.6],"to":[9.4,6,9.4],"faces":{"north":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"},"south":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"},"east":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"},"west":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"},"up":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"},"down":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"}}},{"from":[7.3,6,7.3],"to":[8.7,12,8.7],"faces":{"north":{"uv":[4.5,0.5,7.5,3.5],"texture":"#p"},"south":{"uv":[4.5,0.5,7.5,3.5],"texture":"#p"},"east":{"uv":[4.5,0.5,7.5,3.5],"texture":"#p"},"west":{"uv":[4.5,0.5,7.5,3.5],"texture":"#p"},"up":{"uv":[4.5,0.5,7.5,3.5],"texture":"#p"},"down":{"uv":[4.5,0.5,7.5,3.5],"texture":"#p"}}},{"from":[6.9,12,6.9],"to":[9.1,13,9.1],"faces":{"north":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"},"south":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"},"east":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"},"west":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"},"up":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"},"down":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"}}},{"from":[6.85,1,6.85],"to":[9.15,1.5,9.15],"faces":{"north":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"},"south":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"},"east":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"},"west":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"},"up":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"},"down":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"}}},{"from":[6.85,2.5,6.85],"to":[9.15,3.0,9.15],"faces":{"north":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"},"south":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"},"east":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"},"west":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"},"up":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"},"down":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"}}},{"from":[6.85,4,6.85],"to":[9.15,4.5,9.15],"faces":{"north":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"},"south":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"},"east":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"},"west":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"},"up":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"},"down":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"}}},{"from":[6.5,13,6.5],"to":[9.5,16,9.5],"faces":{"north":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"south":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"east":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"west":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"up":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"down":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"}}},{"from":[7,16,7],"to":[9,18,9],"faces":{"north":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"},"south":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"},"east":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"},"west":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"},"up":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"},"down":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"}},"rotation":{"angle":45,"axis":"y","origin":[8,17,8]}},{"from":[7.5,18,7.5],"to":[8.5,20,8.5],"faces":{"north":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"south":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"east":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"west":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"up":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"down":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"}}},{"from":[5.5,13,7.5],"to":[6.5,17,8.5],"faces":{"north":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"},"south":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"},"east":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"},"west":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"},"up":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"},"down":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"}}},{"from":[9.5,13,7.5],"to":[10.5,18,8.5],"faces":{"north":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"},"south":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"},"east":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"},"west":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"},"up":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"},"down":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"}}},{"from":[7.5,13,5.5],"to":[8.5,16,6.5],"faces":{"north":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"south":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"east":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"west":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"up":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"down":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"}}},{"from":[7.5,13,9.5],"to":[8.5,16,10.5],"faces":{"north":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"south":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"east":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"west":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"up":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"down":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"}}}],"display":{"thirdperson_righthand":{"translation":[0,3,1],"scale":[0.75,0.75,0.75]},"thirdperson_lefthand":{"translation":[0,3,1],"scale":[0.75,0.75,0.75]},"firstperson_righthand":{"rotation":[0,-20,8],"translation":[1,3,0],"scale":[0.7,0.7,0.7]},"firstperson_lefthand":{"rotation":[0,20,-8],"translation":[1,3,0],"scale":[0.7,0.7,0.7]},"gui":{"rotation":[0,0,-40],"scale":[0.72,0.72,0.72]},"ground":{"translation":[0,2,0],"scale":[0.5,0.5,0.5]},"fixed":{"rotation":[0,0,-45],"scale":[0.8,0.8,0.8]}}}
EOF


cat > src/main/resources/assets/potatosword/models/item/wand_stupefy.json << 'EOF'
{"gui_light":"front","textures":{"p":"potatosword:item/wand_palette","particle":"potatosword:item/wand_palette"},"elements":[{"from":[6.5,-2,6.5],"to":[9.5,-0.5,9.5],"faces":{"north":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"south":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"east":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"west":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"up":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"down":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"}}},{"from":[7,-0.5,7],"to":[9,5,9],"faces":{"north":{"uv":[4.5,0.5,7.5,3.5],"texture":"#p"},"south":{"uv":[4.5,0.5,7.5,3.5],"texture":"#p"},"east":{"uv":[4.5,0.5,7.5,3.5],"texture":"#p"},"west":{"uv":[4.5,0.5,7.5,3.5],"texture":"#p"},"up":{"uv":[4.5,0.5,7.5,3.5],"texture":"#p"},"down":{"uv":[4.5,0.5,7.5,3.5],"texture":"#p"}}},{"from":[6.6,5,6.6],"to":[9.4,6,9.4],"faces":{"north":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"south":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"east":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"west":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"up":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"down":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"}}},{"from":[7.3,6,7.3],"to":[8.7,12,8.7],"faces":{"north":{"uv":[8.5,12.5,11.5,15.5],"texture":"#p"},"south":{"uv":[8.5,12.5,11.5,15.5],"texture":"#p"},"east":{"uv":[8.5,12.5,11.5,15.5],"texture":"#p"},"west":{"uv":[8.5,12.5,11.5,15.5],"texture":"#p"},"up":{"uv":[8.5,12.5,11.5,15.5],"texture":"#p"},"down":{"uv":[8.5,12.5,11.5,15.5],"texture":"#p"}}},{"from":[6.9,12,6.9],"to":[9.1,13,9.1],"faces":{"north":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"south":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"east":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"west":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"up":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"down":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"}}},{"from":[6.85,1,6.85],"to":[9.15,1.5,9.15],"faces":{"north":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"south":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"east":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"west":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"up":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"down":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"}}},{"from":[6.85,2.5,6.85],"to":[9.15,3.0,9.15],"faces":{"north":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"south":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"east":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"west":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"up":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"down":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"}}},{"from":[6.85,4,6.85],"to":[9.15,4.5,9.15],"faces":{"north":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"south":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"east":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"west":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"up":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"down":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"}}},{"from":[7,13.5,7],"to":[9,17.5,9],"faces":{"north":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"south":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"east":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"west":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"up":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"down":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"}}},{"from":[5,14.5,7.2],"to":[11,16.5,8.8],"faces":{"north":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"south":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"east":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"west":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"up":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"down":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"}}},{"from":[7.2,14.5,5],"to":[8.8,16.5,11],"faces":{"north":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"south":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"east":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"west":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"up":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"down":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"}}},{"from":[7.4,17.5,7.4],"to":[8.6,19,8.6],"faces":{"north":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"south":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"east":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"west":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"up":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"down":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"}}}],"display":{"thirdperson_righthand":{"translation":[0,3,1],"scale":[0.75,0.75,0.75]},"thirdperson_lefthand":{"translation":[0,3,1],"scale":[0.75,0.75,0.75]},"firstperson_righthand":{"rotation":[0,-20,8],"translation":[1,3,0],"scale":[0.7,0.7,0.7]},"firstperson_lefthand":{"rotation":[0,20,-8],"translation":[1,3,0],"scale":[0.7,0.7,0.7]},"gui":{"rotation":[0,0,-40],"scale":[0.72,0.72,0.72]},"ground":{"translation":[0,2,0],"scale":[0.5,0.5,0.5]},"fixed":{"rotation":[0,0,-45],"scale":[0.8,0.8,0.8]}}}
EOF


cat > src/main/resources/assets/potatosword/models/item/wand_expelliarmus.json << 'EOF'
{"gui_light":"front","textures":{"p":"potatosword:item/wand_palette","particle":"potatosword:item/wand_palette"},"elements":[{"from":[6.5,-2,6.5],"to":[9.5,-0.5,9.5],"faces":{"north":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"south":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"east":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"west":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"up":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"down":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"}}},{"from":[7,-0.5,7],"to":[9,5,9],"faces":{"north":{"uv":[4.5,0.5,7.5,3.5],"texture":"#p"},"south":{"uv":[4.5,0.5,7.5,3.5],"texture":"#p"},"east":{"uv":[4.5,0.5,7.5,3.5],"texture":"#p"},"west":{"uv":[4.5,0.5,7.5,3.5],"texture":"#p"},"up":{"uv":[4.5,0.5,7.5,3.5],"texture":"#p"},"down":{"uv":[4.5,0.5,7.5,3.5],"texture":"#p"}}},{"from":[6.6,5,6.6],"to":[9.4,6,9.4],"faces":{"north":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"south":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"east":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"west":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"up":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"down":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"}}},{"from":[7.3,6,7.3],"to":[8.7,12,8.7],"faces":{"north":{"uv":[0.5,0.5,3.5,3.5],"texture":"#p"},"south":{"uv":[0.5,0.5,3.5,3.5],"texture":"#p"},"east":{"uv":[0.5,0.5,3.5,3.5],"texture":"#p"},"west":{"uv":[0.5,0.5,3.5,3.5],"texture":"#p"},"up":{"uv":[0.5,0.5,3.5,3.5],"texture":"#p"},"down":{"uv":[0.5,0.5,3.5,3.5],"texture":"#p"}}},{"from":[6.9,12,6.9],"to":[9.1,13,9.1],"faces":{"north":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"south":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"east":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"west":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"up":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"down":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"}}},{"from":[6.85,1,6.85],"to":[9.15,1.5,9.15],"faces":{"north":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"south":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"east":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"west":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"up":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"down":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"}}},{"from":[6.85,2.5,6.85],"to":[9.15,3.0,9.15],"faces":{"north":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"south":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"east":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"west":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"up":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"down":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"}}},{"from":[6.85,4,6.85],"to":[9.15,4.5,9.15],"faces":{"north":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"south":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"east":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"west":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"up":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"down":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"}}},{"from":[5,13,7],"to":[6.5,18,9],"faces":{"north":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"south":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"east":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"west":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"up":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"down":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"}}},{"from":[9.5,13,7],"to":[11,18,9],"faces":{"north":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"south":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"east":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"west":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"up":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"down":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"}}},{"from":[6.5,13,7],"to":[9.5,14.5,9],"faces":{"north":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"},"south":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"},"east":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"},"west":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"},"up":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"},"down":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"}}},{"from":[7.1,15.5,7.1],"to":[8.9,17.5,8.9],"faces":{"north":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"south":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"east":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"west":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"up":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"down":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"}},"rotation":{"angle":45,"axis":"y","origin":[8,16,8]}}],"display":{"thirdperson_righthand":{"translation":[0,3,1],"scale":[0.75,0.75,0.75]},"thirdperson_lefthand":{"translation":[0,3,1],"scale":[0.75,0.75,0.75]},"firstperson_righthand":{"rotation":[0,-20,8],"translation":[1,3,0],"scale":[0.7,0.7,0.7]},"firstperson_lefthand":{"rotation":[0,20,-8],"translation":[1,3,0],"scale":[0.7,0.7,0.7]},"gui":{"rotation":[0,0,-40],"scale":[0.72,0.72,0.72]},"ground":{"translation":[0,2,0],"scale":[0.5,0.5,0.5]},"fixed":{"rotation":[0,0,-45],"scale":[0.8,0.8,0.8]}}}
EOF


cat > src/main/resources/assets/potatosword/models/item/wand_lumos.json << 'EOF'
{"gui_light":"front","textures":{"p":"potatosword:item/wand_palette","particle":"potatosword:item/wand_palette"},"elements":[{"from":[6.5,-2,6.5],"to":[9.5,-0.5,9.5],"faces":{"north":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"},"south":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"},"east":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"},"west":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"},"up":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"},"down":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"}}},{"from":[7,-0.5,7],"to":[9,5,9],"faces":{"north":{"uv":[0.5,0.5,3.5,3.5],"texture":"#p"},"south":{"uv":[0.5,0.5,3.5,3.5],"texture":"#p"},"east":{"uv":[0.5,0.5,3.5,3.5],"texture":"#p"},"west":{"uv":[0.5,0.5,3.5,3.5],"texture":"#p"},"up":{"uv":[0.5,0.5,3.5,3.5],"texture":"#p"},"down":{"uv":[0.5,0.5,3.5,3.5],"texture":"#p"}}},{"from":[6.6,5,6.6],"to":[9.4,6,9.4],"faces":{"north":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"},"south":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"},"east":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"},"west":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"},"up":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"},"down":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"}}},{"from":[7.3,6,7.3],"to":[8.7,12,8.7],"faces":{"north":{"uv":[0.5,12.5,3.5,15.5],"texture":"#p"},"south":{"uv":[0.5,12.5,3.5,15.5],"texture":"#p"},"east":{"uv":[0.5,12.5,3.5,15.5],"texture":"#p"},"west":{"uv":[0.5,12.5,3.5,15.5],"texture":"#p"},"up":{"uv":[0.5,12.5,3.5,15.5],"texture":"#p"},"down":{"uv":[0.5,12.5,3.5,15.5],"texture":"#p"}}},{"from":[6.9,12,6.9],"to":[9.1,13,9.1],"faces":{"north":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"},"south":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"},"east":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"},"west":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"},"up":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"},"down":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"}}},{"from":[6.85,1,6.85],"to":[9.15,1.5,9.15],"faces":{"north":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"},"south":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"},"east":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"},"west":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"},"up":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"},"down":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"}}},{"from":[6.85,2.5,6.85],"to":[9.15,3.0,9.15],"faces":{"north":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"},"south":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"},"east":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"},"west":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"},"up":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"},"down":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"}}},{"from":[6.85,4,6.85],"to":[9.15,4.5,9.15],"faces":{"north":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"},"south":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"},"east":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"},"west":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"},"up":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"},"down":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"}}},{"from":[5.7,13,5.7],"to":[10.3,18,10.3],"faces":{"north":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"south":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"east":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"west":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"up":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"down":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"}}},{"from":[5.3,13.8,5.3],"to":[10.7,17.2,10.7],"faces":{"north":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"south":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"east":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"west":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"up":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"down":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"}},"rotation":{"angle":45,"axis":"y","origin":[8,15,8]}},{"from":[7.6,19,7.6],"to":[8.4,20.5,8.4],"faces":{"north":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"south":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"east":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"west":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"up":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"down":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"}}},{"from":[3,15,7.6],"to":[4.5,16,8.4],"faces":{"north":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"south":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"east":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"west":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"up":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"down":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"}}},{"from":[11.5,15,7.6],"to":[13,16,8.4],"faces":{"north":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"south":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"east":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"west":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"up":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"down":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"}}}],"display":{"thirdperson_righthand":{"translation":[0,3,1],"scale":[0.75,0.75,0.75]},"thirdperson_lefthand":{"translation":[0,3,1],"scale":[0.75,0.75,0.75]},"firstperson_righthand":{"rotation":[0,-20,8],"translation":[1,3,0],"scale":[0.7,0.7,0.7]},"firstperson_lefthand":{"rotation":[0,20,-8],"translation":[1,3,0],"scale":[0.7,0.7,0.7]},"gui":{"rotation":[0,0,-40],"scale":[0.72,0.72,0.72]},"ground":{"translation":[0,2,0],"scale":[0.5,0.5,0.5]},"fixed":{"rotation":[0,0,-45],"scale":[0.8,0.8,0.8]}}}
EOF


cat > src/main/resources/assets/potatosword/models/item/wand_accio.json << 'EOF'
{"gui_light":"front","textures":{"p":"potatosword:item/wand_palette","particle":"potatosword:item/wand_palette"},"elements":[{"from":[6.5,-2,6.5],"to":[9.5,-0.5,9.5],"faces":{"north":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"},"south":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"},"east":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"},"west":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"},"up":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"},"down":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"}}},{"from":[7,-0.5,7],"to":[9,5,9],"faces":{"north":{"uv":[0.5,8.5,3.5,11.5],"texture":"#p"},"south":{"uv":[0.5,8.5,3.5,11.5],"texture":"#p"},"east":{"uv":[0.5,8.5,3.5,11.5],"texture":"#p"},"west":{"uv":[0.5,8.5,3.5,11.5],"texture":"#p"},"up":{"uv":[0.5,8.5,3.5,11.5],"texture":"#p"},"down":{"uv":[0.5,8.5,3.5,11.5],"texture":"#p"}}},{"from":[6.6,5,6.6],"to":[9.4,6,9.4],"faces":{"north":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"},"south":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"},"east":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"},"west":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"},"up":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"},"down":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"}}},{"from":[7.3,6,7.3],"to":[8.7,12,8.7],"faces":{"north":{"uv":[4.5,0.5,7.5,3.5],"texture":"#p"},"south":{"uv":[4.5,0.5,7.5,3.5],"texture":"#p"},"east":{"uv":[4.5,0.5,7.5,3.5],"texture":"#p"},"west":{"uv":[4.5,0.5,7.5,3.5],"texture":"#p"},"up":{"uv":[4.5,0.5,7.5,3.5],"texture":"#p"},"down":{"uv":[4.5,0.5,7.5,3.5],"texture":"#p"}}},{"from":[6.9,12,6.9],"to":[9.1,13,9.1],"faces":{"north":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"},"south":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"},"east":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"},"west":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"},"up":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"},"down":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"}}},{"from":[6.85,1,6.85],"to":[9.15,1.5,9.15],"faces":{"north":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"},"south":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"},"east":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"},"west":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"},"up":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"},"down":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"}}},{"from":[6.85,2.5,6.85],"to":[9.15,3.0,9.15],"faces":{"north":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"},"south":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"},"east":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"},"west":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"},"up":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"},"down":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"}}},{"from":[6.85,4,6.85],"to":[9.15,4.5,9.15],"faces":{"north":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"},"south":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"},"east":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"},"west":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"},"up":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"},"down":{"uv":[8.5,0.5,11.5,3.5],"texture":"#p"}}},{"from":[5,13,7],"to":[11,15,9],"faces":{"north":{"uv":[0.5,8.5,3.5,11.5],"texture":"#p"},"south":{"uv":[0.5,8.5,3.5,11.5],"texture":"#p"},"east":{"uv":[0.5,8.5,3.5,11.5],"texture":"#p"},"west":{"uv":[0.5,8.5,3.5,11.5],"texture":"#p"},"up":{"uv":[0.5,8.5,3.5,11.5],"texture":"#p"},"down":{"uv":[0.5,8.5,3.5,11.5],"texture":"#p"}}},{"from":[5,15,7],"to":[7,19,9],"faces":{"north":{"uv":[0.5,8.5,3.5,11.5],"texture":"#p"},"south":{"uv":[0.5,8.5,3.5,11.5],"texture":"#p"},"east":{"uv":[0.5,8.5,3.5,11.5],"texture":"#p"},"west":{"uv":[0.5,8.5,3.5,11.5],"texture":"#p"},"up":{"uv":[0.5,8.5,3.5,11.5],"texture":"#p"},"down":{"uv":[0.5,8.5,3.5,11.5],"texture":"#p"}}},{"from":[9,15,7],"to":[11,19,9],"faces":{"north":{"uv":[0.5,8.5,3.5,11.5],"texture":"#p"},"south":{"uv":[0.5,8.5,3.5,11.5],"texture":"#p"},"east":{"uv":[0.5,8.5,3.5,11.5],"texture":"#p"},"west":{"uv":[0.5,8.5,3.5,11.5],"texture":"#p"},"up":{"uv":[0.5,8.5,3.5,11.5],"texture":"#p"},"down":{"uv":[0.5,8.5,3.5,11.5],"texture":"#p"}}},{"from":[5,19,7],"to":[7,20,9],"faces":{"north":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"south":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"east":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"west":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"up":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"down":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"}}},{"from":[9,19,7],"to":[11,20,9],"faces":{"north":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"south":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"east":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"west":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"up":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"down":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"}}}],"display":{"thirdperson_righthand":{"translation":[0,3,1],"scale":[0.75,0.75,0.75]},"thirdperson_lefthand":{"translation":[0,3,1],"scale":[0.75,0.75,0.75]},"firstperson_righthand":{"rotation":[0,-20,8],"translation":[1,3,0],"scale":[0.7,0.7,0.7]},"firstperson_lefthand":{"rotation":[0,20,-8],"translation":[1,3,0],"scale":[0.7,0.7,0.7]},"gui":{"rotation":[0,0,-40],"scale":[0.72,0.72,0.72]},"ground":{"translation":[0,2,0],"scale":[0.5,0.5,0.5]},"fixed":{"rotation":[0,0,-45],"scale":[0.8,0.8,0.8]}}}
EOF


cat > src/main/resources/assets/potatosword/models/item/wand_patronum.json << 'EOF'
{"gui_light":"front","textures":{"p":"potatosword:item/wand_palette","particle":"potatosword:item/wand_palette"},"elements":[{"from":[6.5,-2,6.5],"to":[9.5,-0.5,9.5],"faces":{"north":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"south":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"east":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"west":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"up":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"down":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"}}},{"from":[7,-0.5,7],"to":[9,5,9],"faces":{"north":{"uv":[0.5,8.5,3.5,11.5],"texture":"#p"},"south":{"uv":[0.5,8.5,3.5,11.5],"texture":"#p"},"east":{"uv":[0.5,8.5,3.5,11.5],"texture":"#p"},"west":{"uv":[0.5,8.5,3.5,11.5],"texture":"#p"},"up":{"uv":[0.5,8.5,3.5,11.5],"texture":"#p"},"down":{"uv":[0.5,8.5,3.5,11.5],"texture":"#p"}}},{"from":[6.6,5,6.6],"to":[9.4,6,9.4],"faces":{"north":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"south":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"east":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"west":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"up":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"down":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"}}},{"from":[7.3,6,7.3],"to":[8.7,12,8.7],"faces":{"north":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"south":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"east":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"west":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"up":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"down":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"}}},{"from":[6.9,12,6.9],"to":[9.1,13,9.1],"faces":{"north":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"south":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"east":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"west":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"up":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"down":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"}}},{"from":[6.85,1,6.85],"to":[9.15,1.5,9.15],"faces":{"north":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"south":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"east":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"west":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"up":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"down":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"}}},{"from":[6.85,2.5,6.85],"to":[9.15,3.0,9.15],"faces":{"north":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"south":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"east":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"west":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"up":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"down":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"}}},{"from":[6.85,4,6.85],"to":[9.15,4.5,9.15],"faces":{"north":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"south":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"east":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"west":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"up":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"down":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"}}},{"from":[6.8,13.5,6.8],"to":[9.2,16.5,9.2],"faces":{"north":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"south":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"east":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"west":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"up":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"down":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"}},"rotation":{"angle":45,"axis":"y","origin":[8,15,8]}},{"from":[5,18,7],"to":[11,19,8],"faces":{"north":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"south":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"east":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"west":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"up":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"down":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"}}},{"from":[5,18,9],"to":[11,19,10],"faces":{"north":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"south":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"east":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"west":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"up":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"down":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"}}},{"from":[5,18,8],"to":[6,19,9],"faces":{"north":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"south":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"east":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"west":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"up":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"down":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"}}},{"from":[10,18,8],"to":[11,19,9],"faces":{"north":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"south":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"east":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"west":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"up":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"down":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"}}},{"from":[7.6,16.5,7.6],"to":[8.4,18,8.4],"faces":{"north":{"uv":[0.5,8.5,3.5,11.5],"texture":"#p"},"south":{"uv":[0.5,8.5,3.5,11.5],"texture":"#p"},"east":{"uv":[0.5,8.5,3.5,11.5],"texture":"#p"},"west":{"uv":[0.5,8.5,3.5,11.5],"texture":"#p"},"up":{"uv":[0.5,8.5,3.5,11.5],"texture":"#p"},"down":{"uv":[0.5,8.5,3.5,11.5],"texture":"#p"}}}],"display":{"thirdperson_righthand":{"translation":[0,3,1],"scale":[0.75,0.75,0.75]},"thirdperson_lefthand":{"translation":[0,3,1],"scale":[0.75,0.75,0.75]},"firstperson_righthand":{"rotation":[0,-20,8],"translation":[1,3,0],"scale":[0.7,0.7,0.7]},"firstperson_lefthand":{"rotation":[0,20,-8],"translation":[1,3,0],"scale":[0.7,0.7,0.7]},"gui":{"rotation":[0,0,-40],"scale":[0.72,0.72,0.72]},"ground":{"translation":[0,2,0],"scale":[0.5,0.5,0.5]},"fixed":{"rotation":[0,0,-45],"scale":[0.8,0.8,0.8]}}}
EOF


cat > src/main/resources/assets/potatosword/models/item/slipper.json << 'EOF'
{"parent": "minecraft:item/handheld", "textures": {"layer0": "potatosword:item/slipper"}}
EOF


cat > src/main/resources/assets/potatosword/models/item/phone.json << 'EOF'
{"parent": "minecraft:item/generated", "textures": {"layer0": "potatosword:item/phone"}}
EOF

cat > src/main/resources/assets/potatosword/models/item/pie.json << 'EOF'
{"parent": "minecraft:item/generated", "textures": {"layer0": "potatosword:item/pie"}}
EOF

cat > src/main/resources/assets/potatosword/models/item/thermometer.json << 'EOF'
{"parent": "minecraft:item/handheld", "textures": {"layer0": "potatosword:item/thermometer"}}
EOF

cat > src/main/resources/assets/potatosword/models/item/tablet.json << 'EOF'
{"parent": "minecraft:item/generated", "textures": {"layer0": "potatosword:item/tablet"}}
EOF

cat > src/main/resources/assets/potatosword/lang/ru_ru.json << 'EOF'
{"entity.potatosword.patriot": "Патриот", "item.potatosword.potato_sword": "Картофельный меч", "item.potatosword.tablet": "Планшет", "item.potatosword.phone": "Телефон с тиктоками", "item.potatosword.pie": "Пирожок Колобка", "item.potatosword.thermometer": "Градусник", "entity.potatosword.arkady": "Аркадий Паровозов", "entity.potatosword.kolobok": "Колобок", "itemGroup.potatosword": "Картофельный мод", "item.potatosword.wand_levitation": "Палочка: Вингардиум Левиоса", "item.potatosword.wand_incendio": "Палочка: Инсендио", "item.potatosword.wand_stupefy": "Палочка: Ступефай", "item.potatosword.wand_expelliarmus": "Палочка: Экспеллиармус", "item.potatosword.wand_lumos": "Палочка: Люмос", "item.potatosword.wand_accio": "Палочка: Акцио", "item.potatosword.wand_patronum": "Палочка: Экспекто Патронум", "item.potatosword.slipper": "Тапок судьбы", "key.potatosword.skip": "Скипнуть тикток", "item.potatosword.wand_fart": "Палочка: Пердус Максимус", "item.potatosword.wand_pelmen": "Палочка: Пельменус Армагеддон", "item.potatosword.wand_chicken": "Палочка: Курицус Превращайтус", "item.potatosword.wand_sock": "Палочка: Носкус Вонючкус", "item.potatosword.wand_slipper": "Палочка: Шлёпус Тапкус", "item.potatosword.wand_disco": "Палочка: Танцулус Обязательус", "item.potatosword.wand_tiny": "Палочка: Уменьшайтус", "item.potatosword.fork": "Служебная вилка", "block.potatosword.computer": "Офисный компьютер", "entity.potatosword.clerk": "Клерк"}
EOF

cat > src/main/resources/assets/potatosword/lang/en_us.json << 'EOF'
{"entity.potatosword.patriot": "Patriot", "item.potatosword.potato_sword": "Potato Sword", "item.potatosword.tablet": "Tablet", "item.potatosword.phone": "Phone", "item.potatosword.pie": "Kolobok Pie", "item.potatosword.thermometer": "Thermometer", "entity.potatosword.kolobok": "Kolobok", "itemGroup.potatosword": "Potato Mod", "item.potatosword.wand_levitation": "Wand: Levitation", "item.potatosword.wand_incendio": "Wand: Incendio", "item.potatosword.wand_stupefy": "Wand: Stupefy", "item.potatosword.wand_expelliarmus": "Wand: Expelliarmus", "item.potatosword.wand_lumos": "Wand: Lumos", "item.potatosword.wand_accio": "Wand: Accio", "item.potatosword.wand_patronum": "Wand: Patronum", "item.potatosword.slipper": "Slipper of Fate", "key.potatosword.skip": "Skip video", "item.potatosword.wand_fart": "Wand: Fartus Maximus", "item.potatosword.wand_pelmen": "Wand: Pelmen Armageddon", "item.potatosword.wand_chicken": "Wand: Chickenus", "item.potatosword.wand_sock": "Wand: Stinky Sock", "item.potatosword.wand_slipper": "Wand: Slipperus", "item.potatosword.wand_disco": "Wand: Discotus", "item.potatosword.wand_tiny": "Wand: Shrinkus", "item.potatosword.fork": "Office Fork", "block.potatosword.computer": "Office Computer", "entity.potatosword.clerk": "Clerk"}
EOF

cat > src/main/resources/data/potatosword/recipe/potato_sword.json << 'EOF'
{
  "type": "minecraft:crafting_shaped",
  "category": "equipment",
  "pattern": ["P", "P", "S"],
  "key": {"P": {"item": "minecraft:potato"}, "S": {"item": "minecraft:stick"}},
  "result": {"id": "potatosword:potato_sword", "count": 1}
}
EOF

cat > src/main/resources/data/potatosword/recipe/tablet.json << 'EOF'
{
  "type": "minecraft:crafting_shaped",
  "category": "misc",
  "pattern": ["III", "IGI", "III"],
  "key": {"I": {"item": "minecraft:iron_ingot"}, "G": {"item": "minecraft:glass_pane"}},
  "result": {"id": "potatosword:tablet", "count": 1}
}
EOF

cat > src/main/resources/data/potatosword/recipe/wand_levitation.json << 'EOF'
{"type": "minecraft:crafting_shaped", "category": "misc", "pattern": ["  A", " S ", "S  "], "key": {"A": {"item": "minecraft:feather"}, "S": {"item": "minecraft:stick"}}, "result": {"id": "potatosword:wand_levitation", "count": 1}}
EOF

cat > src/main/resources/data/potatosword/recipe/wand_incendio.json << 'EOF'
{"type": "minecraft:crafting_shaped", "category": "misc", "pattern": ["  A", " S ", "S  "], "key": {"A": {"item": "minecraft:blaze_powder"}, "S": {"item": "minecraft:stick"}}, "result": {"id": "potatosword:wand_incendio", "count": 1}}
EOF

cat > src/main/resources/data/potatosword/recipe/wand_stupefy.json << 'EOF'
{"type": "minecraft:crafting_shaped", "category": "misc", "pattern": ["  A", " S ", "S  "], "key": {"A": {"item": "minecraft:redstone"}, "S": {"item": "minecraft:stick"}}, "result": {"id": "potatosword:wand_stupefy", "count": 1}}
EOF

cat > src/main/resources/data/potatosword/recipe/wand_expelliarmus.json << 'EOF'
{"type": "minecraft:crafting_shaped", "category": "misc", "pattern": ["  A", " S ", "S  "], "key": {"A": {"item": "minecraft:iron_nugget"}, "S": {"item": "minecraft:stick"}}, "result": {"id": "potatosword:wand_expelliarmus", "count": 1}}
EOF

cat > src/main/resources/data/potatosword/recipe/wand_lumos.json << 'EOF'
{"type": "minecraft:crafting_shaped", "category": "misc", "pattern": ["  A", " S ", "S  "], "key": {"A": {"item": "minecraft:glowstone_dust"}, "S": {"item": "minecraft:stick"}}, "result": {"id": "potatosword:wand_lumos", "count": 1}}
EOF

cat > src/main/resources/data/potatosword/recipe/wand_accio.json << 'EOF'
{"type": "minecraft:crafting_shaped", "category": "misc", "pattern": ["  A", " S ", "S  "], "key": {"A": {"item": "minecraft:string"}, "S": {"item": "minecraft:stick"}}, "result": {"id": "potatosword:wand_accio", "count": 1}}
EOF

cat > src/main/resources/data/potatosword/recipe/wand_patronum.json << 'EOF'
{"type": "minecraft:crafting_shaped", "category": "misc", "pattern": ["  A", " S ", "S  "], "key": {"A": {"item": "minecraft:diamond"}, "S": {"item": "minecraft:stick"}}, "result": {"id": "potatosword:wand_patronum", "count": 1}}
EOF

cat > src/main/resources/data/potatosword/recipe/slipper.json << 'EOF'
{"type": "minecraft:crafting_shaped", "category": "misc", "pattern": ["LL", "LS"], "key": {"L": {"item": "minecraft:leather"}, "S": {"item": "minecraft:string"}}, "result": {"id": "potatosword:slipper", "count": 1}}
EOF


cat > src/main/resources/data/potatosword/recipe/phone.json << 'EOF'
{"type": "minecraft:crafting_shaped", "category": "misc", "pattern": ["III", "IRI", "III"], "key": {"I": {"item": "minecraft:iron_ingot"}, "R": {"item": "minecraft:redstone"}}, "result": {"id": "potatosword:phone", "count": 1}}
EOF

cat > src/main/resources/data/potatosword/recipe/pie.json << 'EOF'
{"type": "minecraft:crafting_shaped", "category": "misc", "pattern": ["WWW", "WPW", "WWW"], "key": {"W": {"item": "minecraft:wheat"}, "P": {"item": "minecraft:potato"}}, "result": {"id": "potatosword:pie", "count": 1}}
EOF

cat > src/main/resources/data/potatosword/recipe/thermometer.json << 'EOF'
{"type": "minecraft:crafting_shaped", "category": "misc", "pattern": ["G", "G", "R"], "key": {"G": {"item": "minecraft:glass_pane"}, "R": {"item": "minecraft:redstone"}}, "result": {"id": "potatosword:thermometer", "count": 1}}
EOF

base64 -d > src/main/resources/assets/potatosword/textures/item/potato_sword.png << 'EOF'
iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAACH0lEQVR4XsWVIUhDURSGz8QgCmqYWIYbE8RkMBgMBsOCSSyCwWTQ
Bc0uGESm1gUxGUREiyyYhhgMA0UMBoXBZMqKbCgYxDb57zxv993d97z6rvODsffGtu+cc885j+ifCf2VPx4eqOn++6H65HL+SQCQ
5w+mmvy7O+e0n/9wBdFmuwJecrCYnKT58Q5XdaxWgOX9QyNC+Fy4pbvrgrg+yZVoJhET1xdXZacS1gKQM0cAslwFAQAch5UjUMsO
+UY6Z3S6VgJQQdm53N9hPQA+c1PaTb9oAzRiuNettF4BP1Q5sBYAlowKMma48xleSIHHEBNwU3qk0VhULJmJsYjn2Kly3AfqAZaD
YuWRBvuiRFSfcS+srWJZ3tNFtLSyTYm5pBCYysGvjkAnl8kd7mhjUJ+ERgFAJv/QRK4TeeE7BZClp9+dp5dtuW8TQla8X/gKPEOp
bL3bAZ+5WvafZM5op4AzZ2Y3l4koI0YN3Y6GsyEH2iNAJqlsJx2vZsSXXi8PKTEdlkatARruN5kbgUocLYRrL6fDzgv3+HxxeUu8
G/2RD75jyAI0IirA5LJVQoVsZO45BZCvzUQo0k1CBqmMPB1B0FaA5XtnjbVafiMhVQlaCVcAXHJkLssBAgByEEHlLiCvVdadJpuI
Dzgvudm4MW00oAPLEYAahE5kUx5ybzxyZh9YLbEHYgp44fB7KxFNqK7eVmXf1ITYcrzpWlWFTziISZZmrfMMAAAAAElFTkSuQmCC
EOF
base64 -d > src/main/resources/assets/potatosword/textures/item/tablet.png << 'EOF'
iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAABNElEQVR4XmNgGAWjYIABI7r9SiJy/2nppntvHqHYicIBWR6RVUEz
+5csmMTA8u0biiOYYLbR2nIQiEnIY/jDxYUSyiwgCWyWH9i3jWYhAXMEKDrADkAHZyRSGHiiUqjqgC/LgrCaB48CGAD7nJWB+hgH
wBoCYAfQCYw6gGAI7AxAjQ/3Db/BkUOqONlp4I27O6revC1g/u+TxqjirCfA/IXRd1HFo+Tg/L6JExjCAn1Q5AmGAAbAlUBJFYcC
ujqgKL8Awz90dQA2gNUBIr/D4GrzK7hQ9MHkEn4j4hYERBggenahFaAikDTL8AWr9QyYJSG9AUZRTG9AVwc8eXQHw3/gBgmoOgZV
kaD6mlbVMLrlsIYJvEUEcwQ9AHKrCB4F4MbBt280tx+9STbgjdJRMAoGHAAAs/NlWNtbjFAAAAAASUVORK5CYII=
EOF
base64 -d > src/main/resources/assets/potatosword/textures/item/wand_levitation.png << 'EOF'
iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAABEklEQVR42mNgoAKIdW/9zzBQAGT52uZv/wfMEdgcsLnj/39CIYSu
hmSgJCL3H4RBBoEcAHMEumUg/syS29QNIZDFH7ZogDHMcmQMswxEgxwIwjRxBAijW4xsCboDqO4IfIkQ2XJkB1DdEdgcAIt3dIup
ZvmCZ/hTOSwqaGI5MSGS4T8FwwF0s7wv5xTYAciOoEk5QMhyZEfQ3ef4LKdJNiTFcqrWG6CCiBTL0Yttii1fkGZFks9xFdlkW26n
JIeCQeLE1B8gjE8tUZZfW+BGtOXojqDYcpilMEeQYiDVLCfF51RJ7eQGO9UspyTYqWb5aLCPnGBHdwDdLUd2wIBaTlcHgCwbsLhH
dsSAWI7NEfSyHACoOzI8cqyiGwAAAABJRU5ErkJggg==
EOF
base64 -d > src/main/resources/assets/potatosword/textures/item/wand_incendio.png << 'EOF'
iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAABCklEQVR42u2VsQ3CMBBFPQR1ilSsAAV0jEBHi0TBGNmAATIEUzAA
DT01Fa3RB510OYyx47NdgKVTlMjye3d2zsYojG5mrKk1AL/vjK0m4RKw+6GMS07OiR7tpLEILAQBkpAwvF82yhUC+HacPoPgPAiG
JwQRWSQQEswhUkBdwncIOZwLqEu4BGjfJVgN3l+t95TTVmSBh1TksHwXKAY/rV8CXCJLH/gG5xLFM/fBs/yGMXDVewONKAYu23Yy
vN/OozL/1LJHwxdtMwh8D7k/EL65QfBzvwqGS4lkOEFJImZBNXhM5iqnfWzZ1eApZVeD/8v+O2WXAsXhXKAqvKgAYNX2nktUgbsk
SsEfHrLl+3EXx/gAAAAASUVORK5CYII=
EOF
base64 -d > src/main/resources/assets/potatosword/textures/item/wand_stupefy.png << 'EOF'
iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAABEElEQVR42u2VsQ3CMBBFMwA0gKBLEQqYgCIFEhJiFDZhAwbIEEzB
ADT01FS0jn6kk44jOHZytguwdIoSWX7vzs45yxTGabQ0WaoB+Gu+M8kk2gTMYm+6KiTneI9ilhsEFoIASUgY3u/TUrdCAD8v6yYI
zoNgeEIQEUQCIcEcIgXUJWyHkMO5gLpEmwDtuwSrwauHsZ5y2oogcJeKnMerD4Fo8Otk0whwiSB9oAvOJaJnboMH+Q194Kr3BhqR
D1y27cHw6lh6Zf6tZfeGb4v8LfDd5f5A2OY6wW/VwRkuJQbDCUoSPguqwX0yVzntfcuuBh9SdjX4v+y/U3YpEB3OBZLCowoAlmzv
uUQSeJtELHgNgjPfDg4UHBgAAAAASUVORK5CYII=
EOF
base64 -d > src/main/resources/assets/potatosword/textures/item/wand_expelliarmus.png << 'EOF'
iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAABEklEQVR42u2VsQrCMBCG+xDOBQuCs4sgKILg4nt09AlcHHwDH6AP
4VP4AC7uzk6uKX/h4DxrmrSXZNDAUVpCvu8u6SXLFMZpvDFZqgH4a3kwySTaBMz6aLoqJOd4j2KUGwQWggBJSBje7/O9boUAfl6m
TRCcB8HwhCAiiARCgjlECqhL2A4hh3MBdYk2Adp3CVaDVw9jPeW0FUHgLhU5T3YfAtHg11nZCHCJIH2gC84lomdugwf5DX3gqvcG
GpEPXLbtwfCqXHhl/q1l94avivwt8N3l/kDY5jrBb9XWGS4lBsMJShI+C6rBfTJXOe19y64GH1J2Nfi/7L9TdikQHc4FksKjCgCW
bO+5RBJ4m0QseA22IQTluuRTHgAAAABJRU5ErkJggg==
EOF
base64 -d > src/main/resources/assets/potatosword/textures/item/wand_lumos.png << 'EOF'
iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAABE0lEQVR42mNgoAJobQj6zzBQAGT5t7fT/w+YI7A54P/Xuf8JhRC6
GpKBkojcfxAGGQRyAMwR6JaB+LcvtVE3hEAWf9iiAcYwy5ExzDIQDXIgCNPEESCMbjGyJegOoLoj8CVCZMuRHUB1R2BzACze0S2m
muULnv3Hm8phUUETy4kJkSn90RgOoJvlpw7VgB2A7AialAOELEd2BN19js9ymmRDUiynar0BKohIsRy92KbY8gVpViT5HFeRTbbl
dkpyKBgkTkz9AcL41BJl+bUFbkRbju4Iii2HWQpzBCkGUs1yUnxOldRObrBTzXJKgp1qlo8G+8gJdnQH0N1yZAcMqOV0dQDIsgGL
e2RHDIjl2BxBL8sBmm1SoKXCbMoAAAAASUVORK5CYII=
EOF
base64 -d > src/main/resources/assets/potatosword/textures/item/wand_accio.png << 'EOF'
iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAABEUlEQVR42u2VsQrCMBCG+xDOBQuCs4sgKE4+Sh/Ad/AN3Fw6+gCu
bk4+gIu7s5Nryl84OM+aJu0lGTRwlJaQ77tLeskyhTEudyZLNQBfnl8mmUSbwPpiTFeF5BzvUYxyg8BCECAJCcP7/HjXrRDAz9O0
CYLzIBieEEQEkUBIMIdIAXUJ2yHkcC6gLtEmQPsuwWrw6mE/5bQVQeAuFZls9x8C0eCzw7UR4BJB+kAXnEtEz9wGD/Ib+sBV7w00
Ih+4bNuD4VW58Mr8W8vuDV8V+Vvgu8v9gbDNdYLfqo0zXEoMhhOUJHwWVIP7ZK5y2vuWXQ0+pOxq8H/Zf6fsUiA6nAskhUcVACzZ
3nOJJPA2iVjwGswNHcr8YM2MAAAAAElFTkSuQmCC
EOF
base64 -d > src/main/resources/assets/potatosword/textures/item/wand_patronum.png << 'EOF'
iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAABEUlEQVR42u2VsQ3CMBBFMwR1ilTMQEHJKGzAAGQC2CAzIAagQEyA
IkoqWqBCojH6kU46juDYydkuwNIpSmT5vTs75yxTGItlabJUA/DT9W6SSbQJnB9P01UhOcd7FKPcILAQBEhCwvC+O9a6FQL4th03
QXAeBMMTgoggEggJ5hApoC5hO4QczgXUJdoEaN8lWA1eXYz1lNNWBIG7VKRcrT8EosE3+0MjwCWC9IEuOJeInrkNHuQ39IGr3hto
RD5w2bYHw6v5xCvzby27N3xa5G+B7y73B8I21wleVzNnuJQYDCcoSfgsqAb3yVzltPctuxp8SNnV4P+y/07ZpUB0OBdICo8qAFiy
vecSSeBtErHgL5MAakm1tv05AAAAAElFTkSuQmCC
EOF
base64 -d > src/main/resources/assets/potatosword/textures/item/slipper.png << 'EOF'
iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAAU0lEQVR42mNgoBeQk7P5D8NkabTJuwPHRBuCrpEkQ/BpJmgATPP/
OzZgTJIB6DZjM4RozdgMIVkzsiFE+ZuiQKNJlBGVaHAZQFKyJTu5UiXDUAIAUdbw3Zrv+uAAAAAASUVORK5CYII=
EOF
base64 -d > src/main/resources/assets/potatosword/textures/item/phone.png << 'EOF'
iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAAB3klEQVR4XmNkIBIoicj9J1IpGNx784iRGPVEKQJZHhbTRIx5YLBs
1QQGll/viHIEQQfgsnzSjAIUB+VlTEDhE+sIvA7AZvmxE3uICokHj66A1REKCRaiTAOBQxpgyooBQhMCDxgyCCmBOJAoVQwMDKyM
f4hVShIg2gFsjH9JMphYQLwDmAbaAQMeAgPuACbaJEImYhMLKARgOOWoNwofWQ7GJhaQ5QAQiDvih9cRxAKKckHE4UCwPevs1xBr
HwYgOwSQQdDBEIzQIBZQFALIwOdAOJi7y2kZsXZTtyje77wIbCArwfoVFVAlCo66zAdHgSPfWThNLKAoCk67zQHbw4bkDWveC8Ta
DQZkh8BF95kYCe/iNy2woTCaGEB8CCAVxdc9pjGw4Yjr69/VSao5iQ8Bpj8MhLDmjiywGhBNLCArBPAB5W15xNpNWjYERYH4lhKc
hr/06QFjkBoQTSwgPgSY/jK89+vEaS4sJ4DUIOcKQoB4BzD+ZfjUUoVhHl9NGyE78ALiHcD0l0GkrhnTMKKTMXZAtANcXtwi2qew
PgExgKADQD2cqDDUXlBObg5Ws6dMnkKS5SBAsOoA9Y7+sAkR4xkMQKhXBAIEYxDUywUZRCogxnKiQgAGaNU9BwCM8LyosAst9QAA
AABJRU5ErkJggg==
EOF
base64 -d > src/main/resources/assets/potatosword/textures/item/pie.png << 'EOF'
iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAABkUlEQVR4Xu2WMU8CQRCFT38CIYbCGGNCR2FtqIw/wZKKmtIfYWFJ
YkdlaWVNSaztiRaG8kJJqWY2vnNudmZuV0Ex4UsIt9zcvbdv9pYrih2JlOXq3Sq1znnXgP1E/e1gEyn8nwQ2MfutYC/XxUn7yHwa
iJfyNeueScVc9Pnh3PR8ez0tbh6/llWKGdcAhD1RC27GM6IacIU7Pbdr8/u7cL7bPw3fTUYiAySuzvhTGAIW3ctBOMXryAyMyDRq
BlTxRGGJZmQ6K8Ma4SYqA5Y4ZjIcL4LGZHTotkDWkRGehjRh74SdXhR3kzjgdSSONDRCAtHsFfGfgiQoAQKtsBP4JSID89lTTfpg
cRw+kvFkWf3Ej4F1nSRqgTTgAeHRsOXWAcSvtoCe01xIOFXcIrSAnku+h2uOCT6D3LE2e7pHbQ3IFC767dqF3x1L45zKAFLwinPR
7mXuhID2hKuztzCkGSNqHKeONaQ44f4bwgg3Y+Elh/Wl/S0nvQ9wIzl4wsA1wNuC4yYza30j0lj3O+GOP+cDuN0RfXHNlh0AAAAA
SUVORK5CYII=
EOF
base64 -d > src/main/resources/assets/potatosword/textures/item/thermometer.png << 'EOF'
iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAABqklEQVR4XmNgGGDASA/7lUTk/sPsuffmEV3shAOQ5R++/AfjjLyO
/8iOoTlAthyXI5ho5QqQ5ecePEQx/sCRs2C+W1QWPFpo5gB0ALJ8x7Y9GOJ0cQAuy0GAJikSFvwVVZ1YY3jXsmnw3ED1ECDFcqqH
AC7L7925w3Dn1C6whejlANVCAJfloODetW0Oo4qZG4blVAsBfJYTKvkoDgFky/WWLYAnOlCwE7KcYgAr6UBF7DQRDTiGFbduXinw
OgAXIDsb4vJ5D8M3knxOVhTgsnyDmQ1JlpMFqBHsyICkKKBWsCMDoqOAVsGONQSwNRpAVSuobEfOarAEB0rtoMKGnDjF0IStHgcB
XJaTYynOKMBlOQgg+5yaqR3uA3TL+Rf1wh06vW4OnE2NYEcGLCAOPsuRwaWoBAY3BgZQBUN2nKMDjFyA7HMQeDlvE6XRjBfgzYYg
y9c9eEVfB8Dimx6WgwA8BGDtN6klS8COQPc5KP5pAVByAai97uHlArbnWUwM3D5ky5EblNQAKAUJKDeAHIELUNtylCgAAVALBmQJ
NkALy0GA6LqAVs0rAKh3OyYoqdwnAAAAAElFTkSuQmCC
EOF
base64 -d > src/main/resources/assets/potatosword/textures/entity/kolobok.png << 'EOF'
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
EOF
base64 -d > src/main/resources/assets/potatosword/textures/entity/kolobok_angry.png << 'EOF'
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
EOF
base64 -d > src/main/resources/assets/potatosword/textures/gui/video0.png << 'EOF'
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
EOF
base64 -d > src/main/resources/assets/potatosword/textures/gui/video1.png << 'EOF'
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
EOF
base64 -d > src/main/resources/assets/potatosword/textures/gui/video2.png << 'EOF'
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
RU5ErkJggg==
EOF
base64 -d > src/main/resources/assets/potatosword/textures/gui/video3.png << 'EOF'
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
EOF
base64 -d > src/main/resources/assets/potatosword/textures/gui/video4.png << 'EOF'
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
EOF
base64 -d > src/main/resources/assets/potatosword/textures/gui/video5.png << 'EOF'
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
EOF

base64 -d > src/main/resources/assets/potatosword/textures/item/oldgod.png << 'EOF'
iVBORw0KGgoAAAANSUhEUgAAAQAAAAEACAYAAABccqhmAAEAAElEQVR42uz9yc8uSZbmh/2Ombn7O33zHePGHDlXZWZVdZW6m1Q3
WxQEUWiSICFBEEAB+gO40FaCllpJS2210EIbCqAkEk1AEJvqru6aq7JyzsqMjMgY7o240/fdb3wnH8yOFmbm7t/NzFbvtHktEZER
N77BX3e3Y+c853meA7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1
W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1
W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1
W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1
W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W7u1W///W/K//t/9b1WBICC3/pOmv9IXSvqvAmLM6M+1
/28Wid8loKK3fqARwWAxGIxCBRQiaAFiQCT+lb9JxSAILsTfrSZeoDEWA4h6bLoMi8FIB+IRFCdKoZZChMKAQbFGcQScAevAWmUq
grMWCsEZoXSOwgqFKM4K1liKosCVBcWkwO4/pHjjd5DqAN1eotdfoCYgYiGAhHTXRBBTYaRExKAGvAFVhykm4BwgiLEEiffYGJM+
swUcYIAWRUENIhahjM8kBBRFTEMgYJgi/dO6/RRRj3qPiCGI0PmOEDylNViJPxtr8FggYEQAh9AB8ffEN0ExgCp4PE7j5/UmoFIj
VBgqkEAIHiQglGi7RfwNoh58g2pLCA2yWRG6Le1qRahrJF1XfMYGIwaMwatQ3XmIe/htoKQ7/5jtk5/RLFds60DXbanbls4HOsAH
JagQFIL3+PSXIgR1+CB0IeC9Aoag4I0QxKACQQ1dMKh2KB1eBdX4weMdEVQtASGooB5CCAB4Df1tDyghvQuqEDTQKYQgaAeqgaCB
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
V5F/7iNvPUwDqLoWsk9mLX3bcnX5jpubC7Q1MmqxFXk+57vv/pH1Zs6L159QztaU5VwMK4ZBEoPcEB2Ho2PQkxbgT81BJ9KQD7IG
tZnME+Ic4eHhQZSL6mnyq1QAWWbZ73c8PNwTfKBvW3Cepj5w/u5HdncXfPX7f+Ti/JyiWmK1ZP5VZUVd1/j44Njc0A/SYqngcb3D
2pIin2O0SKHreidMPqQ/NZmk3eB9TNWVH5pAfTxwOOzF0SYrxLwylvxS0rvpJf9T0tSjsCYO/LyTg8PJ7EcbsbwK0X9v9A0Y24T7
myua3TbacynaXjwPVJw/GCW3Y9/Uk+QYAlU1Yz6b0/ctbVtPt3BRFnjn2O12HA8H0Tsq/8QF6M9IvuKFqFQcEA/9NDNbPvuEZx99
AbpEOTkElTVTdoQkI+lJ77/fbenbFhUc61mFwfHjD9+icZgQD3CTPZKospyQFwQj8xPlxCSFoUcrDzoaPUiJEEd3QWKb8QpTzJid
PcNnmrrrpom1GwbKsiAYg9eyWnDOiTOqktK2tEuev/oVtYfmeI1pdvzFp58yXy349o+/I7eak5MN24c72nYfKweN0QVai8HIxAKM
IZE2y6gPDyjvJIwCzayqxI++dxz2O9quZfCOq8tLLs8vpmz27XZL38sKUEWiiZTUfkrq1UrcXpu2iYIMsbPq2gOLeY62In5CWap5
yfbunm+//4rXn7zhzSefs15tJosqF6WgPvrEywEQPjAD+XOsQKsNmbFThuDgHHVdf5Dg8zQEQkU/gasrMVHxg4hlurbjsH/g3fd/
5Hf/9D9pmhqbzVBobm9uZTMQS0xjNMYo3r/7gdvbC0lxHhxlOSezBdZIL9y0R7S2DE64CsqqyQvRahOrHOG8H/d7iWZfbWiduCOJ
MYgcauNlMq761JOtjxpHZ8FPJhchtgwm7vONtjGBqcf7fjps/TBwffke17fTRL1u+sg6dFgrPAqNj5sgFw1HpQ0oyyrSxIcn5iai
yRdqcPfYrqnw/3Ljf+LPK65LViv8oJifvGB2+ox2GOTvFkT0pa0Mom1mJ9apUorjYS+DXQK+bcSox3Wy2jM5wZSQLVC2imvBZ9jy
BTqvokDJScUwht0mJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQk
JCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQk
JCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQk
JCQkJCQkJCT8f8L/ATfkRy0FrD0IAAAAAElFTkSuQmCC
EOF
base64 -d > src/main/resources/assets/potatosword/textures/gui/sova.png << 'EOF'
iVBORw0KGgoAAAANSUhEUgAAAYAAAADYCAIAAABtD6PGAACiC0lEQVR42uz9aZhlV3YdBq61z7n3vjHmiMzIGTNQQA2ogSxKomhO
EiWKkrplSpba7qY1mJJs62u3ZallsSXRkswftlrTZ3W7u9WayE+iSEocmqyiWRNZE4s1oIDCmEACyDkiMuZ4473n7N0/zn0RkUAC
haoCqQLqnS8LiArE8N7Ld9fde+291uLGP/khTM/0TM/0/Ic4Mn0Jpmd6pmcKQNMzPdMzBaDpmZ7pmZ4pAE3P9EzPFICmZ3qmZ3qm
ADQ90zM9UwCanumZnumZAtD0TM/0vOWPn74E0/ONHAMApo95+In6Ax5+koBOvmx6pmcKQNPzxg+PQY3ShEajTf6D3vaVJkYQBlAB
I2G3/4TpmZ4pAL19scJuL07ehKJjgjUmZlQEMRMFCEsFjtA4+W1mEmE8rH1oBtBAY/p4eqZnCkBv546I32C1YWYkX1n/GECa0QhB
TEWPgQQITb/MLBU86Wj9fQRpMDODgZh2YdMzBaC3FeAAuA0yeAx67I3gy+E3EjAYKa/8xrq2sQgYCBYQAcQUAEEVoRkMRqOYA8wQ
SAMZVWHqoEL75ujAOO0EpwA0PW/acTAnIBABhQMdTUiaRbVAmqmSIBkRRUTgzFRVa6iZ1EyOYgSMFqOkXi51VhQFQxR1zeb8QmNm
1s3O0udApgGjUTUaVt5Ju9vJi6bBECuNoRz39na3ZudnMmKwuzHc2RqNho6W0YigGgg4k0Qp2QQYeFhs1VCpACR1lUJDauNSRwge
Ed+SvrqmuY2gkYimgIn59OOcc2YGmsbD5vQ1kYgk4QAYLD0is/SBTfmsKQBNz9ERmAMAxAlkGM3MSE0lDYRqUYxwMNBgsNQpUU0B
MzPnxGjKmkVSUGEiKuoqZJVvNJdXWifPNeYXo5DmhBlNYlDLK0h/f2tz89aV7vx8a6abF3nRandmF6W7uLN5a3lxYX7h1Gw56m/v
HGzdGvZ2cowyGSGWapoQR6xu1ibVGxP6UIjUugEiUuOGGiAwAy19Q42jiGY1EJEETRxgwgg1MyEI0iYNo7yhlxbHCktR1TB9v00B
6FvokOnG+5pkjYhQnBoMpmYUGKMYNOiE/CWMhDOqo48KgQCcFBcCmpoSkuCKgEFoFBjMDzUb+dn27CnXmdvpxWy808x8FeLWxvr6
1cvlwT5CVTiBqNG2CAWCUFzWnV1cWT3d7c6M9npZforFTHd1qb10fri7tX/zxbK3XpDEiKlvA5RgooiEJNVMKCISqkBIQkke6zmP
v0jpuZil2sRIwqBqQiGoUPA46Ioh8msoYVjXSiakq9vQ6ZkC0NuZ1iEACEkRjZH2evCkVs+aFAoLApqqo3P0ZmpQRbrpi6nRYKas
6Z6a8xEQlq5wNUWEeGYWeRDd3Oo9iyvnULR85hvl6OalixdfeH7Y321mbraZL843C1eIiyoa089QAlpG9A5ubmxeu2keeWf53D2n
7nkgb3foXHthsdHKN17SanRgw32nQQRANDFRAjBTMyitrn4olrrBWCMQ6xFbQmZD3Rnd9uqlqRtVeEh7gYg6ebm+evljZmAEhHWL
l9DZgTALSO3g9Lwpd9mpI+I3HQABIESEZHxtADqEoXr2TgWVagJ4eIeMUEWsVCOpBKEwAiIGo1k9KU9VD1RIRAPMFePoR769cu+7
ZmZPC7xZvHn5xRefekzHe3MzjblOu+mdaOUsOAu0MkArAiaEA9QIcbkhCxHjUXXQ6w3MdU6ePn3/A7OLy6AM97b3tjY6jWywdSvs
bDRQEsEgEQAt0kiIkKCGmu2h1R2iGGpqJr0uJpTUmaVGThIAYQIzERGkI8WgQEzP+qiM4mu/sOkucNjjJuCLhsrqV3J6phXQ2/Ke
kG7rYjBLJAfs8K5tWt9+6yLG0oQcFAoozkHMnEIQYGZQwAyk0VCTzkpa/TONpiAJ8arRmzIbaB5ai2ff8Z5Gowtg/9b1xz/7qcHW
rbtWl2eXlylGq6ClmhksEDSmn5Qu+tQBmQYzzcyaDcy32v1xuLXx4mMvP9teOHH3w48snj47LkOELd+72lu7Nrj5gi/3QEKgMJIi
PGq7rOayaCA0PW0zJv6IJCkgxEzVwJrJTmySwpSWk5mBhkBTR6ilfk0oJFX1NW8DllYpE+skQASVNFOb7hO8Wcf9dz/4wPRV+GZD
IBIQEjBTmjnSw4RGodULOKkhSQ3W4cqxAXBKIdRUTSESURc7AhDmSQGF8GKOJonwgaiIunxQOnRXzz3y/kZ7hp6Xn3/ys7/2iy0b
33P+ZLegs4qmRAULktq+dDXbpBarWe20FJQubFWYz7JOpzPf6la9wUvPv7C7ub28dMKZy1qdfH7Bt1qD0TBUYwdxCYfq5klSNcga
ghItzGPUMGos4dGSIy19fV2xOFhOEUAAFSqYvkUgr15H4PFTQwyP/aoIKOt9gikATQHobQxAUl8CFtUBXigwSbUFWJcy9YzLp4Ex
ADOaIc2NAkxpCk44EqabuBehwYE51QPehHSgqHe9IczNrVy4v4yIo+Ezj3/h2S9++uFTi+dXZjwq0SCIhKbrEEgDdDu8bo/1KUcX
tCZeWJwZnVq32ZiZmekf9F669KIF7c4vSLvtWp3W/EqoWA2qTAFXqVNQaGImkx9dX/Qiqd/kEWQkcFBLyOTEUUQtwR8FNEMkIhmP
4eUdWZxDSLLJmTwpO1wLMOiEFZqeKQC9TQFIRAxmmrqwuuAxmpoZhZOGjBRBDjih1ON3GMBIqCDWpU8SgpqjiLiYvgJ0qCdigKP4
XlmN2Fw6dU8E80IufunzG5cuvvvecwsNkTgmTZh6kroNQc3C6OtyulZ3eTX5DYOKsNVpNRrZ1sbaxtrN2cXFRntOsk5z5kQ1jmU5
jFbBg0ZVkl7q3SDD0ZIlybTrZId7lYfYkUuWGiurOWkLRCBUUk0l9feL3JEDqql9neCXgGKEUcygJAjHqYfEFIDe3gCULrXD3iZ9
EBP5IEKR+sJL/E+925ImPMJJDWWkqYE1iy10CqkM0SRCAlGRKi5Sxsr9Ss6/+4OdpdX2TPeFpx7bevHiuy5caIppHMNU1WK9QaTH
mhU5VIS98tEDoDrCk8LEYpkd8jcwL5iZaWoYv3zxhRgxt3ISWQZPlxVVaaEM3kXC0RwsbQgcAyDSJtP349CTjgjrWVr9rOu9RZdo
I0sENugOVfp3KILqpyek0MxIpF9HypR+npLQb/OTuGOaEAKqQYwWkqyq5mkn2isQmkoSGJxA0ncSpiFGCJiLb7miBfGjEPNmp93u
wmCq0BhiOOgdxBh39w4uvPM9zYUVAJee+NK1Z5595z33OsagFY1iApjUy8CT7q/mYYXE8WWlWrlqoImAngJALfWPrBAiSDMvopCF
TnOmadef+eJwb/f+b/82aTVG/bmle5bXXvziaDgqXCpXRBEn4/XETqc+6A7oA6CKr1gXTF2YHeONxaBmEBK+JqsPvUIOG7R6i6oW
4RrgeJvMZXqmAPT27cDq2VRqYtIt2ZiuZDJNyerrXUUACAUQMQfNSrIS+naz0V1uthezdmc4KvvD0fzcfKvThctAQVRQDvb31K3v
7261VpfnTp4B3dUXnn/u8ScfvOtu72hhrEzMCQ4VqcftftJ87hWbkjwmOU0dWhpqpQqIBqimHtEbQS0c7zs1d33ryhc+cuudH/gO
ATTvnnzw0evPPTYe7LQxefY4HIjBvhZVvdodpHFpxQETGcqrVWoExdU9mqpOGZ8pAH2LYVDdB4iZEgqTydxd60vpUL2Q9gvFmbmx
MfpMWouLZ+4rOvMuawOyu7fdq3Rx9UKz2ZyQJoJMqtF4e6cXLBtGPvjQw3DZ5o2bn//Up+8+taqKqgwF4GWCJxSzYFDSji5XQs3k
dkJEAAEdqYagMSCSzMTVW91iaZQ+0XA5QD1wemnm1kHv6d/46Ol739FqN/LZhdMPvW/94mPj/b0GxMEFGGlfdTX8sIE6/DK+GrPM
ajybNKd3gBceVUOv/0unZwpAbz/40Xr7bqKFIgVwYJpuJQRITDAoiHRj5NJY6C6uRrjuiQtZawFwoA73N9evvdDMuLF3Y7C3W43H
oRobBeK8d3RNdfn5C+c1hLUb17/42c/cc9f5lZUlcYwHe2V/P4ORovWFKMpopoA58axJaUU8qi9oJsKcpCFCI80oBoSakzEjJmp7
I0UJNToSFpc7za6Ea0/+Vn+wc//7vzNrtlcffPfas89U+ztNwARqahbtdrLmODS8Yob1Wthx+KreLva6HcvUkucI61WAOxDV0/fp
FIDevhxQ7acjmGjEj3URk0sZCqBiXrpWa/nC/KkHqtKPBlXWXkYc721dv/LScxs3X3ZVry3W9j4TFgISIi4oQslhyEo/2xC/v7W1
cf1aK5OTK4uu01o8fdrGw62XX+xvrxUELSLNwzXRue7wQp44IkqqfSh0tRICIiJaj68mXdwxDoUQC2m0pZrWdNgp/F2rc8+98GSW
Ne569P3S6C6cu2//0rPlaMfBhKbmDIEwUiYMPY4aUh6S1LxD4ZMYex52ssa0Q33HW4AkpS4MSblS010Gm4zXpmcKQG+3widxLCRc
PequV/oIi2Sol3JphiR6cME0NheXLjzYmjtl6vvbO81W6/oLj62/fLHc2ykyXJjNmtlMZlGUhKYflnq56PxOKSdOnG+352ca9uSX
fmvYP3j2mScfevejhDBvLd53v15xe2svF6IFAFUBlZ61NqJ2wSCjQcwoNA8TtagqztXLQmY1Uz1pdHTCuRiJpPyCGdWMgeoyd8+Z
s5cuPhuz/N5HHvWtTn5idbAROdzLCVCcGVCpQUQmuzpKwjkXNa0Y1GqM29CHtYXa4ecUkLTiAKpx8rKoWb3mY2I4pvwQOCcG0yhi
mFZAb9qZjuG/icjnSaFg9b/skO6NNbsLEN6RoK+sYGd5+aF35Z1lsCiHBy88/YUrF780XH9pwZcnZvKFlmsyuDiGVjBT07SoqDAI
SuPOGOcf/kA+M3vz8oubV19+4K6zzsKVl18aHBzMzS+Q0llYinCDvZ2McJTUCZrR1GCRUE84epoInXf1tN0ANSTni9QXiUHS5pAw
rQsYDSZMJUl6UDVmmHN5d3bhxSsvi/cLKyuDcjS7vLK9t0crM7Okaz/cja7BhRBJ9j1MBLPq7dPyenuRclhOsp6N1atTJGpZrioU
AudExAlSqZVUqUw95BR9phXQ27L14u2N1uHgWFjfcoX0hFSg+lZj9lRz4WRWLFD97vr1i49/Nh5s3bW0MNNoAlWppak6IMJMREFC
eSTA1P649N0zxeysVaMbLz5/er7T8bE9Vyx08qvXXvj8tZceeM8HtN1qtefK9lI12HUMAuqEwXVQgTlQLDOKAmJqCFGgE8InbQ7U
a0AKUmmUtOBtWg/4akhJUOAAwKrcFfedOnH52ScbjaI1O591O8v3P7z27OM5xmmETqhaZNJqiSRLRqQ9aTM71I/d1lUdMeoxmVRP
dpwn7VqyMrOkrJuAjiUzNBB6fBdyet6kM93p/KbAnonVHu9UGNnRNeR8JEOjM3fvI37hVNZcZMxffvrxpz79q/McP3B6pZvTUBoj
k3RDmPqjtLOYmA8DQRmOqoWVM/B+3N+Oe1vLnUKqA4z3srB3z6n5GY9rl16YmV+gy9uzJ0rLYjIISTUAjNCk4BAVB+fhxCiUJBWL
qbmqiwaNjFHUqALLhDlQGHKqgxIm3sH5SZNmRCVx2LJ4YXHu0mNfHG5vSojd+aXuybv6VeKZXLSagEr6krRpbaamE8rGjlDdJsEc
aauHrHeZDo08atGHGaBidPBuom7BMUWYgvG1aaPpmQLQW/8vQ5L0SW6XO5oxkFEQYqxGli9ceDBbODkIJt4998XPXX/+8XMnZ+dn
m4YQEEqrKq0czUxDDAYTJFWVCJ1QhAJgVIXO7Dw0XHv5xYIldWRhJAgeilitLq/ooHfjykudxcWF0+daCydKJVUlCfTrKZMAiXVO
5KwClMkAj4QnMmpy+RCBTzItwJE5JZnJChmjaoIrS06HKoiIZRN6aqb1/Je+WPb2qDhx+nzenS9DpEUiymQ10ZQWk2qdMJqqmcGJ
8865Q4mapCChqBYnq0HpO2rQs9o8vzbRj4ZoFhRHbbDBFKqY9l9TAHo70j/HhdgCOhxZAE6uc5XK/Nz5h5vLF7SUDPzKFz/V33j+
wolOxirGkVp5aJkcGQNMIVqrtjhZHjKYxRCY+Wans3Ht2trNtXbTQcdWrw16kqaj1aXO9ReeHPb24Btzq+dKyORRAsIIBFVFNEYw
Xa+maqLmIY70ZE7kZO597vJcJCNF0nVcz+EnhHQyrXYiTuCgNA1mAVp2Cj9TyBOf/2wsR+LYWTo5NlYa6JQSki7dLKk7DoeGNW0c
NUSNBAQJmGol3cRJCEyvFWmgQnQid03UPzVpfydr57U12RR9pgD0Nu7E6k1BU2qkmoM5GIOYUrMKrebKXTMnz0EzlHrpyS9We9dX
FnLqgDqmlUBlCMkDSFUT4ghuM69IH8QQmnlrf+cAAYX4ps+cBWrqnKIhgKVIbNLWr12HK5qdBZe3YnLlQW23EWExye4nKlgzEOJN
vNEhqTrNYoX6sSX6mySVEg0aTQ+/E1SYQlPBRgQwQMvlxa71di4//ThcHrPOzOl7hlljRFMhxGobNkItqkWDKiEijpIeVrJkZdLB
36nDnSwN2fGbQTLMfsWSkWLiyjh9p04B6G2JPkmErbXlBpNYnSJw2RiZNefmzt4XIGblxSc+1wj7pxYa3ioHc3QCn2bKiX6pZ0zH
CG4zs3RRUUGYUswtrayGccidECrCOv7B1KAOYbHZ2l67qWUQl2eNdhXSNVi3IWnBJ8ICzEAn3rvMMc+YF8gcnYFGTTuJqhpj1Env
pmA0piXuI+FGAgJRRQyoIipjcFZdOLm0/sKzuzevUTI/szp79qE+GhEZKUnUrqkHcwJHS0VWVEIIIY2IRHxjwJE0qCLijnmMTIDJ
OQhfI9RoeqYA9DboxBJZbHCgF3HJsBl+DB+KRj63YJJ5L08/8ZmD7eeXZkVsJBKd4EiDlToRSyoHHqLP5BLH0YiNbm5+SeBIRIQS
MSaXDmPiZMVYwPr7e5sba7A6xEfMRM2ZSRpqGwIsIiVRCOmMGeEJb+ZUBEJHeucd8zQpT0RPMFNQeWSsQ7PkeZSqMCUiTBHNAlRP
Li688KXPy3CEmC+ceqiYOVvFnMjN6qdJ55ASiYTkJOODdKBP6wJ3EO6/+vWv1waQfIiOYU0yzIfItP6ZAtDbtgZK6mua1pqmNBiW
fGzF7Mm7om9I4a69/NytS0+fX2zlVopGqJomE/ZDq9ZXXVd2LLG5NhYSyXKXeUAyx5D6DYupAQSVEIODyuLc4mA07vV3LZZQ9WQG
9ag9CyMsGswsmoKAQtSICMQYq1jFqDQ6hUbEKKhogVZajGYijkfLieoIL07oAKFQnHMp18KUiN2Gb3N08+VnvQeMq2cfUOmqOZBw
jt4ZLa1KEgLIRMmeHDS8Fy+4zb6+1moc+1PvCSVjfMRjhmTp6yNjZIxqOjXkmALQ27YLqzkatRDVNKqyiq69eKq5cCoYBwd7Lzzx
+fNL84WqWKQZzZnJK64WwF4vPcYg4jWoWjBhs9mMKmliz0SoCEQY6azRmFlaaXbaw97e8GCHGmBRLHizDHQTbw6FIbVTNLWqsmqs
4zRZCsoysjIEWKkWjKUh1upWq5NWhXUEWDIdtFRMJacjhUYiQseLs63dzes7Wzcp2ujOdE+eGxpNvEE0TeGiMRojEA8VK1C1oFbF
qDgOw0h6+MOwwdteO4tm8VUgbt7Mm8mhL8D0TAHobUlCp0EwjWai6oK0587cg0bLe7n02BfmvDZ9bc2aGoL0R45sjL96p5f5bHzQ
C9UIEotGq6okk8wJmfjfZGVGHkSZO7naaLg46g92tjxUY2UwS3VXvfOsBlPTEKsqVmOtKsRAq2jqxCBGp3AKB/Mwl7YCJivTR8M/
iNSZgoCppWFVEribmVoAwsmluY0rL4Zx30RmTp0NRXesksJgHbxwsg8woahSWGoEAqCcSC/SK50m6gl4a5cxex3gTip/OVLQT88U
gN7GXFB9QbjKfHP5dDG34nyxs7a2d/Pyqfk2dWy0dEXVmRT1joremVfCK2oj894hVtvr1y2OZpYWS1+U6pWSzMwIiSaDSlsLJzsz
C4WXzbVrOhw0nIdBySiITAUYHCBpn9BMYN7REI1mpNYOQgQc4I9ZKVvNtkzwwur9Zam5JJDJjrau7JRUatXOJIvjmy8+R5hvdJqL
J0dKhQNEjKIT36Bj1DtSYXa0mpgsO2o+iKRzZAquJ15VSB67NaRa7zW/YHqmAPS2gR8FE/1MUZfNnjlnkmupW9evnj0571yofUGV
gMT6Tm5wqZF5Ddx5Bb7BZmaaV55/CnFUdJunH3nXdlUcaDakLyUbMR/Qu9mF1XsfNANi3Lh5c7Ez640uWZmqOjADMiRPfPOAJ32N
NBSDmImlC92Y7PKPHpzV43weGWKkeNPUOAmoqjZxAjMYqMJIreY7jbWXLg12d4yu2ZmF82r1kI+TLSW+xvtbkOIGk5jMC4WmqRgS
QhzF1fFqE9+l27AswhSmUzHGFIDe5gCUlk6olcLNLRadDumuvfx8wwazhWcVJCqMljInUsXg3JF5/e10kh0LrEl/4wbRaDPtRn/r
5s0XLnpw7uTJ0+9+v1+8p2ycGhbLmD+L+TOnHnqUPqOzyy8/lyN2ug0FxIQRDpJRMjCDikUP8zAxpamYeYqniJhBJ0hTL/ZNlBNM
7HmqyExpSoFmUFg0S1d5/bU1lEZTpVFzF7pZvPLs09QAh/nl1VApRZVxks0caw37HTpS0kQsrWvXxgKmgajTQ+otgcNffRsFJNGo
EJpwykK/eWcqRv2mO1qrA7xa3p1ZAUSrwcb1F07MN0VHisk+HJSkc+6oSbDXKXp4ZKADgPDUU8ud5578zUfe98HW8nx3eaU7t6Rl
QOb6g/7+/q5rdGF6+eKT11987u6TixKH4ETgRSY7RFObOJElfamBRqEjtdZgTVKgby9M7pDJBfNCMytvjx1l7dcs9Yc6nm1lL629
3Nu8T1Vbcyf7m9vjcjt3KcU0HubtTKLTYFpPFa1OTqxTYmGH8Wq1A0G9BzqdtE8roG9pKpowiJpnY9b7Lizf31jLq0Ezz7ReUjyq
c0SN9R811dfFoDrKJt3tqTbbKk7Odx7//GcvX3w2xgreS7NdRdnc2pubXzjY2/7CJz/y/Jc/d255runMUUEDNUWGMkZJI3urrSpw
+MAMMHNm3iwX5uJkIrt4naoPpKk58tU0r4jU+nQzh5hZnC3synNf1krhWnOn7h1qHlAoJfKVjP6hTysmkfJ1lTV5ERUprMelNUlM
9wynFdC3OgDBnElFVywsVs5bwOblF2c8Tc3owUOLQdBM4+EesRCvue1rZnUSlplaFBqhVK7MzmWu8cLjn79+6eLqyXONZmd3e7us
huvPHexubnSb2YNnT3qajyGZsFr9a6NYAjthSniuHwNAsUSVOObO1Wk8WisuKAYQdyh/JsBrQnvFULw2JklhGALSdGmmcW3r+vDg
RHt2sbOyemv9ZYv7QDALjLdHYLwKhiOMIqbqQIMaoaAziojWWlPeoXK80/+dnikAvR2LUqMYTFx7aWlvHH1vZ7y7tlJES8SIHTp3
1D3O8WDi17k4ks5jEmsTjUNYzkrm2r7dXS5744PLz2yOSiIAsVXkp0/PN4oGEBDgyNpkLMlIJ6axYtTjQclMbU4yDlIayXpHMq1J
ToyCaj/D2iBVlanwqSWzNjHhP96VGkjVlGYhHnGm4dauvXTiwt1S5POrp3vXDuoox68C7qk+U+cEUSkpe3CiQXlV3zp9N04B6Fvu
EDCXRdcsmnNex1tr1yRUWQOBMdZUc82sTPTtX9s9Wep8PhWrQIj63NhoF51WA6YOEVoRMIXFsZiHiTeTEGDRRInU7AnhXlHLcGI9
X7diRkucd20dNjGdBW8rKGhAYDQVl4yarc6zN62d4ZOfdLJzBqWEymyzvbW2Ox6OfdHtzJ/Zu/6SaB8G0k3WgOQIk6l13cVkcVjb
R1OdkKawepaWPMiMZLJQm9gxcWLFbXWhND1TDuhtfKJZ1u5I3mw2W+s3LxeZSOJGYrQ3591PmDB5Uyg0WgyVxrHFUquSUSVqRslI
Z+oRBZVQBSrJsgOeSDN3uUMzRVGKwZURZdAyRDvSptkhP4NjSnSDBWJssbQYX5VXmhykJxVJUvmLo+s0io3r1yBZ3ug2OvOlkqih
7jDQ/aiIStp7giLiJE3Tk4sZJmtI9R+kJSRTPYxftVcUktMzBaC38ymD5u0ZiCuKHFW/lQExQs29ecHAtc0r6+gZQRSLYiEjchFn
QAiMkSGIVg5BRAGVOhzVTRYPXw1AyZLQKUVrJEou7nxlm0g9tgztVBiJaBPPxkmJlLTpdkyzOkmGDfPdxu7alVhVpuaa3ZEVkIx0
h9nQh+s8lnReToxMGa+qmpAqUfiv5swIEbrafHq6/jwFoG+lHozmXN7qGiTE4HVYSMSxlPc3CYDMWMvNCaNRzLLUAVURUWlKi4II
DaamgNKZuST1TK7LdqdHZDBFjIzwBq/mlN7gFFAyuT4mNrquUJLtiBjFRFAbG94OQMLalzm9BmpQoGp4laq3s3kjhGHe7lprrjI3
cSy6bZ3HYBCKS/HKRkDUagHLkYeZghGsYTPpQpIT/5R4nnJAb8tjFFFVHmtfUI+KJW92IDIc9DKLueQUiUSAvnm/OzVBEVDCOVBN
Ea02VJ54H6dl5hgTbSJHCzNJR8pX7AUfCsvNJEZTmTBOr3C3OD6oShtMGUUoEYh63IwWMerEb56wevWy0mCkIMy1is0bl5utwuX5
zNLq3ks7ucfEaZ6HOWrJkIxRk/l9nR5mt4Uys7ZpnHBFTKHMh2A7fbtOK6C3VZmjoDkHHpllsL5SYMMqlsMKgnHvoJVlyUmHpjDH
2xPav34AMqHRARkkE59TMiMRj3HIh+vI6aKsGynaoTMr7rx3VGu84gSc+Cq//fSTjygkGqGSNPLHBmCsbfRRB/4gORal6B3nTHzT
F2Frq7ez7fJsZml5ZE4tI7N6axE6cV8ViWTUmkFL8lMDDYpDUK8XmyDH46Z5p8Xo6ZlWQG/56gcA02Q8OZlOCg5TVd8oDvr9RhmG
vYPCeyA5RNxxvUWPFU9183K49aOTJeA73nlo5lLQz4TyONqnNkkxWUh1gpHwBpolebnVG0DHwNBgTP6HkHpTKanBXi/KZjLVgynE
TNU0kpaScA4xwI62qlPL5hIWqmVEgeGtm1cXzp7NxFzmYhXFE3V2dZ1icdsW+GvQaBTCKJTX9zKZnmkF9LZ55anxmCAgVfugmbTn
l6TRGhz042iQORgRiAi+6lKuW6G6G5qothN1gtfdZEl8yoRMVppBbZL6VVdZtbazXpYRwlFcGqwnfpdH7aORSiZNupIq4urJ12vY
pBmPXOBTpI+T1D6ZvQoADh9W7X1fq0ACUbYz6+/cogJwJ0+fH1YAs9pjSI64JNY6+0OK+iiwZ5Ikj5RoqBG02ux1eqYA9C1yNF3N
hIflWWt2Zmm1f9CP5cClGkTEbrfCMjOK0HmKU6WBpDsEnBjj6+/RTfIgjIxEEJZk3Y6kLcNoiOYUmcIbPSRLpshHm4cJcUjn6jwh
Mgk+UtEyaXZeW1plMFikmSNyOKeSUXxqNl/xdcdo4EhVqCKCwTDKC4dy1NvehHFm+Yy5TqyNw5gCiO5U7BgJSY6LYnSggybHbEuG
rtNx+xSA3t4U0FFkXrLNOpwKCeDpika7G6OW/b6r7b/EanMbPTbogaNLnoJI23PUOpOUKQGMdqd2Igky05fU6zh1yAUMUJqJKRmT
EJQZ6UEKTaBCQJw4cUJxeugrWA+y4IyiKmpyzADodXEXaUnRnJkzOsDVwc4KmkGTQ/xtVZ9ZGsgHCyA6Db914yroXGO2MbsSgiYk
lrTlOAHWOgm6rhMJkuKOstLUDk2K7jD2qn/ItD2bAtDbAH2S6Va9zGx0AqaImaiIRpHM00ur29KQJEskvIPHJAfCamMtWG1SXLtp
TdoVGhFV7Y6685pC1hRJkYY8akwy1wSKUbVmnwGYKGjQaJVZEIpAkkuYidRSMBGlREhqFRXO4Ox1FfrJATbJ542igqTdcKQXODGh
kpHeIHa7P3wKck9sjofFmUa2t3FTQ4Q4K1rDckSXHP219jGsg+OPtX+KGC1EjVGTPjWJ2o54c7yq2U0L5IRNMWhKQr/1C6BJkJaI
pMypWpIJEaERZq1WizIZAhM0oblJzrKmef1xC0BT1Nas9ReAFLVXkq6T/WNGalD1EAFNlXWmOqKZisvoRCnGFJ+jTg1KIgNhGk2t
Nm7WOsjPTAFF0jYApqyd097QidA64T2ps2gEgiWx6Gte8mZGtYbP2K/G/YPG7JzLfcialQg0xHrXoE7nqVMbeYcf8kauFKFYPTGb
AtAUgN7aFRANR1zrYUOQVuTSdQxVcRQvIKIGS2s3aWlZ0mWgdocrk0m1TiLtBE8se17Nv9QG0Id082Hbk5LXqUIFzIGqrIIFExOK
s7p8iWZqJlK3NJp2BCF1T3bnHMA7QSFJQmERqmaiIC1aNAJCRzGl3amKM9Nks+ZoXsPm+o3Tnbbkme8u9sfbbSegHel0bxsXfn29
QtKsTrmhaQv2Fj82kW2LE7KuHcC0gcJUBNVXtWmIpVkwBLNgGo0xlRq1fOlOxG4a8McYY4yvWTzUxtOY+AMBLu06wlj7/hEeFJIu
yRhQV0laT6UESDkUEiEK0TQ+rwsx/0bWZ+osahEBolk0Kw2VMcJpIoUij2ZtRwUkkHyCanDVbrPYWbtZDQekdBZPVDFFhDmXnovK
cV/or+umEVVDgrzpG3haAb3lAaj2Ckz2XlQ1c6xjN01IFVUCTtUizCcPaJg7Vv+/hjeNqeqkQKgZkztWQDRTWgUY1CEJU0UcQ4hA
FCNgEREQT8DMiaiakRGmTFGkNhHA152NHD3BY7+WE2EEJq4cR9b0aZsRMcWgKXG0XM1UtRheo2nSwxF7ULhmo7HT2+vv7RRFKyuK
veuZMkKVSe41sXJ+Awhkh2N6O9xyAERqb+t6ujeFoWkF9FZngVIXlXTXCZTSxCbFYxHeIEw5yoeepl/dLpSHJdarF5BfBVUWLUYg
gpVJpS6aA+v4CoMFWmRSkHsyg/moqGJMBs0QMTeJ/6thRw+95o+cUQ/LrKNGyl5Rs0WzSlXtjp3WHXE2aSoSNJgJxKnocH93s2i3
i1YXvohWm0BCTFLKzxtFjdrmPtnLiqeJaeL67au8ptMzrYDeIviTNuuYkmG8qalail0w1dFwMCMpmiaxRXYsP/2N9hFf7SvpKIIU
iyU0n6gWUgAPWEptVyAoCGemgEPyhofArHbmOMIXnVAtaScgYUTaFTIgwhyMx4kv1E+NqnrcO/UNP4W6SDIqtWpm0t/b80Xh8kbW
bIf+bi4wi8kH7dVk/OufiNoAGyakO/7Upu/eaQX0NqmBSNKJ2WQpB8iEjhj0DsrxCEBapeMhYfMNt36333wko8/EO/rMpIAUYAEW
4p1zMJpSVYIiqIVAwAnJWt7AOpcwPReBeBFf7wZMQtbrTsuMtfKrrpSO6qDJYo59A08qaVm03Wj09/fNAPjO7MJ4HExNNcZYqUX7
WuwNUzmalqtquxBHToTyU3eOKQC9TTowM4uqRqoZDU7EsfaL2NvdZcqPkUnc1Te8f3L7Nk0KSBaBJwRM469IiSLqCUcSTpB5lznv
nfcprZ2vdEGctER1yFbtuppSdyYpgA6WHXuzpfVDvknvYOcgUHPiQhXGwxLGImuGMuKIeDZ+rbwNUUet1S9VygsLQJiO4act2Fv+
1JctDarRQIODOHOEmVpWNHuDfsaQ5+5w5/DNfd8nhwq4tHl0ONgyhwhoJGNKzTINKToUpnYoJz/2RJLXmLI2e8axYAmrZfQKM1Q8
Ys/f0DxKoKDo4calRIKMXix5Fk62yKm+NhqSVuYG+/ut+UUNgb5trKAgHLXe/n4DGM7a+rr2tKbGWG9ImK//Lqb4MwWgt2TV8yo+
1cxEOLl4qRCDQCQrXGOmfXBrw5lNbGvsTUdAhaqFLF3srBX5Rhq0sqAuCRksxsTuTJxxXlVI0KAphTAZ9iRYgEAoicNKWz61gL62
8/gqLA/N6piMaIheMkpuFk0DTF7xchjNiZDaabthb8fi6aoKyoZaPFznhkFN36jPvCUXapgp1IxmOilDp+gzbcHeugB0xwtASEeS
EiGVeVBHg735mc5Mu1WOx8n8S2FvLvupACCGTOEUtdjCGKNYCatMlTBqLXwXS1uNr1FB1IL+xJaIOBHPekPRJp4bzom7jWR5nZx1
JisfpzCI0ef7B9jaBNECoce0qpwE9gSNQMxYjQ/Wq35P8lZr8URV3ZYy+LWlXBgtwiKY0lDJr+eHTM8UgN4CwCSs92vq5ZoYyxE1
zi4u+mZLQ6yrAda89TfoFMHJgWtuH9jjz29W2VKUHHQEgsZKY21/pkR0ELF68VHsVW8YsYmBoNUOpjz8mhSUU2890b4WDmYygApG
D1l+4pn9Gzejc23CgWl2d9joJXdnB0VDWPa2927danXnWguLZQhfX9Dg68DN1J51CkBv1ZOGzXfshqyWfwWzSqgaSjXAZ82Z2aQX
O6w8kqH6m/AXT0cpBqH50c+9+PmnN8x3jDmTgpSREsBAmmCyb4PX3CuqMYgCJVLEjZpFPRx31RrzN/6wkySFKg4ijVs7fPalvcoK
ZYQoheLIibNYQj7ACV3u8vHBfjkcFs123mhSHL5evHitcnV6pgD0dmrKkr2yTXQICgsEqtEwhmDimLGyCApBvkkipKT0MjiBRjbH
duZXP7H2ySf2RtlcJR6kTyFAdIpXUD53oKKSeT0OQ20Sb2Q4jlm80+T6DkzS0bcIjM7EayPowic+d22z12TWMBiS55EGIjIpciEU
Z4mtYfSeLjdmUhRuLIyJBK+fyLR4mQLQ9NxWz9eDalNn9cwIIgxVqRqNlhVFiPE1Ltmv+5cm+XoIWrnM+6JTuRMf/ezuF5/bi8Ws
0sFELEt1TZRoX2XtRRK7bMnmyyYkMwUy6fWOJtlx4lh0ZCw9eVhHprSgmgSlqp/78sXhs5cBLok0kCJ1zLTeLZIJCwSzSFONIW+4
qErJ80bLvARTik4H51MAmp7XrIA0gvAiLrmEAQaN1bBHs6LZUsOdVArfIABBLShiq+Fa7bySbJwvfuQ3Nz/6uYMRTkXXUoJiTgDx
X427USBaAhdRFdUUtcWk8dBJPle05GRopslprG7XbNLHHdZBKs4cTfKZq+v+k59bi7KizH0mYEIeByYffanDUlNJZwqgyNxw0KM4
NVPJqpi6Q5vWP1MAmp47Mw0THUNtyyGEh+5trFuIedGiyJtFfE6CAGEwgZha01eriwVlQIehnfjUl6uf/8TG+nBJs2W1tkURE35V
AKKZIRqjMgo1+ZkpiBpjkvkg4WFORLxzTsQkIZEaFVCKeaEIKQJz4uY3eosf/tStQVxw3kNGzTbNCGlFZpQM9IevitSxz0YgEx9G
fYvDfn/Y6ixXMQf9xLZkyulMAehbFmpeAxFSOQJGHku2KLyP43Jr41aW56k4eFN8+GoXC5f0HiJgxvK+uxebeczZoCtiPvvsdfs3
v/j8ExfV/Cm69u0k7qGH7OHlTEFONJ2b8W5OZNYwA86JLFDmiXlx887Ng7PGLtAUaYorUqoFoJKcIKFEFEZhSrIgXOdWr/NzH33+
2l5HfVdRtTsyM9cydp94cn17ayz0tYU/SFCjIkaYwuAls3K8t7UWY+jMLKtmTNuWsCn+fBOe6SLifzgCqLatqCP0DAoSFgkRoCiy
0WjcdyHPuzEOXE0Hf/0KBgNEjJKVVd5stGMcMWi04fJq5/Sqf+FaT2TR6OmXt8edX/iNGxtbww8+stxtNGH7ZGWoSNDE6EGvlhlb
IboYZVyJaj6qQqURcKbOotQ3t8QKZ6RY7uC95owiI/ElrfIxAiVYeVOvSsIE6uc3D2Z+8RMXr++2JGsAVbTxhXvOZO3Zj3/u8Wce
v/4n/vAZaPAWTFyoey9jIrtFBJBxGO/vLZw5OYQpRGiaUlBVpyA0BaBv0fM6yCGUdPc2iwYzinMcjwYnzj20t3WliqIUJ7W74dct
hKREEUfJP/+55yPm3/nOR2Y6FridFeHRR8+8eOOS2YyipdGitCo79bknejdevvnB9504d6Ep3Ml0TBSVdMuQD8fY7tnBMDsYsgwM
KlG91jIwR+YGUaupGUKBKLRMPBl9Nmq283aXcznnMmtnIy/7zkYC1WC+sXB1s/OLn3jhZq8dZSlolnHUne2euvDghz76xRef31to
rjayVsEBbRxhRLQUpoaJzb45C0GALGtpQwJEVQzEtAWbAtC3MM9Dhakq77QYNzH7SSoqAvCC4aBXNBoLy6d2rz4XwzirTVy/zmuI
pAhSUvLszMrPf+SFz7+gDz60es99c7OL3TMXlt/9bnzxizvqspDyftDQvHu137v+qUt332h98N13nejkezvjnWG2u+97g2povmLT
pGFwqjQ6I2HROY5LzYqG0kQIVcJEoDGMR+NWo7CqxG7Jg+g5bKOc7+TLc/PLHXgf6Hj5evWhz7643p+NvhO1YRIIy/Li07/51Nb6
yLvlVmfUbjScHpgl95KQctVYE9EiCkFpsQKzKg7hC2UFrSahRlMMmgLQt1qrZSYidQaOGtR4zNYQaZV34qNKSppfl8N+qErfas+s
nNi/spW7tGXzdV8/porKNMPwrgur8yf61w7an/nK3pdeOFicb5w5tbc4f2F+wd/aHSgpVggwZqQvIpYfu9R76eble8+c6DZno7WD
tZLBF8SHyipEqVUXdT7QoBzvbd46dfqU0MHJcDT03nmfbx1suWaT0jQ0YBhjptS4szV4cWNvoc2Tp9rX167/5m+9OI4rlrXMvIcL
iJF+d3ecUV3RqsLWmbOz3oeIismx3jElgpBUIyLEtMhif39bQzwY9Lvzc+Fg1ydFmhhNpqvM31TH/Xc/+MD0Vfjt5nqS2KKOq7BX
0cI4HrkuAAnXrzB7+oJvNKNW++tXWz4pI/gNPAyawUHzvJW3l1+4uk/XNcwOD2T9xv5LL26WlauUgIM5NZgkAqUBtsqY3doZ7fZi
RC5Fiz5XOCIrx+HazRtBY6vTTjFDaig67YODg+FoODM/Z4q9vf3Nre25+cXhcESXiy8mWWC5aQPswM30hvnjF689/tzaWOdFuoQj
PRVKmjGDCBltvDo//t4Pnm1y12EEDapIiR5mRqQgVAosxLg7Dp35E8G03fT9zasNiZbiNozTKuib6kynYL8DAJQ2/6JNeGc7CjSu
HeHtCKzqnL4sMx33YMiKGZiXZHzxjdFQ3hRmiv7Dd2Xf820rme7AIqTt3SnH+RAiSIHkYt4ZJ74ZHi5DIWwOB+Ha9WuXXnz+1uat
KkYjWp32ydUTvYP99bX1CZQyQE+cOimZi6YgZudm+/3eeDScnZ/zmWey+Uqe0xLVW6W4sb6zfmssbkl8V+HUPCwJ6V2aYZmxsPJ7
3n1hsT0CB4SSjhMXEYoYqBpVy6BVXmRVOdrf22m1Ollrrh89nGeKG0LE1+wMND3TCuitSf5MMObQll3qRd+vVqpQWKqY77Rnl6Bx
7/qlplRGe60K6I2olshAc4QjFRyfOzlf+Pzqjc2ADMyNvhQDQyEuo3PCiYkhMhFHYVLti0e0/f2Dg/2DsiopyIvG7NycmfnMJzIm
hQu2Wi0DPCnOaVQza7U6oDO1g739VqNpMBGpRuOXLr04Hg4zcaZiJumbYAqjUojoWWa6+x0PzH7wHV2Lt4gqGdYrAJGkeD2GKUon
++PoOstLK2fyonmweSvTQITEjNehkNMzrYC+NRjow/5HUqTnMfvk1wIghQYPHfb3tjbWnBPvs5RjjtdQSKoZSNzJvz3FtgMQ80QO
y0whVvrq+gcf6f6R7zm/0t7B+KrFPSMJZgIBnCEDPZjVW8QQOtAZnNGJuKqqNrZuvXDphctXrgyHo9m5WUkPEDIejS2qTszLSLbb
nVAFNSMslMPNW+saItXiuLr88svjwdBBxJyYOKQYZqYlH6iZlWo7735H67s/sOhtw+JYzSKtSqnyZqgzoCcVGAwamt7H0Tgr2sLG
tWv7N9YG4lsEnbipxHRaAX3rgLuSCorUZClry41acvFamEWaVWrF3EnLWqPxqNpZa7A0KF5l3G61tSpTxNirxd+HkJRyHpJOAiZi
prG/tODuPXei5bBz0N+rMo88IyfOYZxgQd0cGkWZ/IEo4kTEzAaD0f7Bnmpst1vOOYq7eeNG/+Bgbn5eTR0wGAyLRpHnjZT9MxoN
qnK8MDdvQa9fuVIOR7k4sdpKKFnTCg2mMajRWl19/6Pnv+cDF1p6K2pPJaZlSIUq4MS94hknuaq45t7A+r3xh/7tv/v0Rz65c2vz
oQfvoVSSDG+nPPQUgN7+tY+lYAhVwIzCSKiYZkSW2BUzUChIsTyHeTYO5sjSHJuzy+fv7+/tHaxdbrkAgeIwGgYGnThRGCaG7191
xJN81tPImlKJjhs+X109154/vbHrRmPAIkRSvOqkj2QwK1UDEA2hzgWzYKYERRTW6/f6vUGWZ0VRNPLi2rVrRZEXjQJkr9dz4vIi
T89xNB4WedEoiuvXb/YPDnLnUwQiKdE0agihqsJYgHa3eebsyXMXThWZz+NgpjESRmNQK5FCny0tcCZapy70CFBgyD/561/8yK98
dP3GzWZWDA56s3ON1VNzphGTdetpIfTNcKZj+N8+BsgO9/+NIFQAL+LqikKDwZK4OyFIckAHMgMpjizHwyyXldWTOy9mVRgWjlpb
XRwG+4Fpv1dNNdpXIYMmy3gGwKIwigNbw9B64erWxSvWaq7At7UaDIdj1aM00jS4i7VWLQWZHdnLOkBJ0PUHw5dfvDw3N3P29Jl7
77l7beNGZ6ZlLvfej8ajTrudMsVa7S5M19Zu7h7sZT6l/ViQWAU1wDX88vLywsLC/EwXZBXKKlYHQ166XmKEu1a7mY4QIwRQSWa1
6YFMwMcIGs17SBhLjD5rmgKSP/nk8w++47TAc/JUplXQFIDezkeTVIoCihloAjNIvZWrRwJUGukdUwi8Mwi8QApx+/19i2PXbHUX
lsqNvQKUY9HAzrkU4CzJKegNZRam5EMhQAuVNIe2+JVL4fKaH8Xu/ngUqtDwWafTGfT7jMkO+fDHpjk+D1Gu/tfERkNImG5t3BLV
u+6+4PPV9Cwznw36/STod94R3N/d29zegrhoUU2DllmruHD/XQ8+/NDS8lKj1RAnFkOoNFRhOBhsb230NhsXb60h279/qeVsoBqB
iBRqdmQUn/5nULrc7n/w/Asvb0BNFRS/trF/6YX1Bx84FWKPk6ZyeqYA9DY+NiFpUr1AsyQcgKqqpLG6pUB4M9Paf54mUDNPhsFg
+9bawur5Rru1n7aJ9GiEb6Ya6+Lqa5wrp52YXG3ppSt+d6cTqmIEGEdq2D/oU8RP4rpIscNSy9RE0kjv9jwvg6nBBFpksrdza/NW
cfL0qXEZVJlnmTWbqA1aAbFbW7fGMTinFqPF6uF3PfL+3/XtC8vz5qwsy0pLiwqC3ovLuo252aXZweqp579iz97cm2s0TnbmEPdg
gaJQMUwynxO8goSolqdPLXTaea9fUbwaiebjT1y6975zJs5ixa99/JI4L1Wd0thTAHorwA8n3oD1/whSky8NCVOlTsQXhDFVGwpE
jU6ojE5kd3NLfcPnWTSoCeFqO3lA1Qjz4nH4qa9eASmgoJBFHyeeuupv7szFfKHR0cFwoDEi0kCjRoVLZml12HKKi6aZxhhMTUQO
Q7/AiY8P4Swa7dbG2uz8QlY0TdU779vezDTGxeXlYTU86PUoHFfjuZnu93/fDz7wyEOjWA2roVZak/QE6emcKoxUorSqpCtHixfX
9ubvn8lsYIyGNKZP+1FHuc+qFIvtVuPcmZNPPnXVFTRzzhUb63vPPvfSOx48FXUEw2uEPr92STsZ6k3f21MS+i3BAX1VjlqcOKYw
ZFotjU8fCQxuGP3y3fdtH2xlVVntbBcZwXA4ciZI1FET+oauI6UJqCpZyZUnrhaXN2aiX1Yn8L5otoosd0KaCWhRATiR3Dmf5e25
uaXVleXTK3PLs0XDNxu+KHxR+LzIBSircRVGIqCDCcxhFKoAa3dn1QABvItmc4tz7/+2D2xsrD/3zLOIdvrU8n/8x//Y6fNnD0b9
yiIEhojkjZ1G/nQQB3qFtJut1eWVUOna5maRyXwX3oZUasol42EZSAMhCkdxWZEVly69FCU38QITcHf71n33nncuLXUes7jmJH+M
OrH/n55pBfR2b9FSioRCj8jexKomotfYaLRW2vnu8xcPvU0PI2lIARBVUwnyVSHImIzDfJD5SzeyG+stupUqZuaM8KB1uzPzs3Ox
qsqyNNWU1JqJpxM0szI3dTH3/u67ziwvLnVabYqjSDkqN9bXXn75pcuXL+/t7Hjn6WiO2/u78wv9ZtEGaTAK777vHjq7dWstxvLE
6uoP/uEfbHWa/fEgqkGcIiZsTTisaX9zYiQWzJqt1sPvfc/lGXflyhdOzbZn3C6shMbJqlUNGQKCZqohjk+fWjx3+sTzV/fgc4WA
fmtr55lnrrzv0bui9evCsTYVyoAKjPXE0qb7cVMA+pagiDAZ4ZCSBmJMiYGEQS0GnZmfrzozuzeviyRf5Tr12I5HrL+RisxUSLK9
1eu+dI1mJ80Ktahaz+ajRsLEu4YUGiMUJCOpGoToLi2cWF1Z6HSKIiNohqAaVBtF4+6Fe+57+L5+v//iC5ce+9KX19ZuZj6rynI0
GszPzfcGfY1YXFppd9qj8XB3fydv+t/3g98/s9gdjkeUbFI4pZaPpNUO9XXIsxmhxDBWTuTUXfdthN763qX20qxgk68yCHCkUUIM
TtSLPvzQfS9c/RwAhQ8qlJmnnrp6/30X2k1vWqXaB1BAWP9Ogoxqcifd7zeeZD89UwD6nW3ESBGJh8byr3or1x/Uq79a2/zVHqbp
fuyLVscMGpUIWjuxT1Asje7fQA/mYEapMPPi1VjpijkHF30tp1KdpI71+n2adZoNAyKJPD9xcvXk2RNZtwExwEZawQxGNShNNbAC
IS5zD73rkXsffPDjH/vIV778hKPvD3oPPXz/U08/s7W9u7yyJMIqxp393Yceecfps2f6ZU8neX9Z5uGzUEUYnGPmnPOuCmE0Hk+c
+2nCEro/6N08GJdWnIxzLekLXvnCBlNEJWkWYhyeu/vkwkJzc68EvJKOxfbO/vPP33jve8/HqmeIgFIAkGhOUklUXsN1YAo9UwB6
q8LQq0KZ0+2WZqZqcJws1qUAZCEhxN7OVjbXTf5edyQmapvnN0SKu+C717bd5qBlbhYukOKsKYaIYJ7lePzytWveu9MnTwhpwgA0
u+251ROt2ZmqHKlo9LVMovYwSjaLBoDRbFiW3vsf+IN/cH5+4dO//qm9g92g4b3ve+/nPv/Fufk5NauqIOLe/4FvCzGaOBDO5V78
5StXP/nZT7/04uV+f1h41+20Tp9affS97733gQcMCFE5iUpuz3RP3XPXred29sZFo9Uk+6+Q6Kapo1kkqBKyIl64cHL9S897VxgY
EZ1kzzzz0sPvOO89zYwshB1oY1yZy8z7MUJfoHE6pp8C0Nuhz3qtHMFU6GgiINRiFJFE5xhFk8Ff7p3PN29utkKMIRKilENt66Sx
eqMNmMGF0Lm6rqVrmZCmAjGrLEkkVNfX1zudzslTyyRDYBCrYKtLc+1OYxxGYASNJn4SHwQKzUTF0nANCppGDcAHP/jtNHziE7++
ubu9cGL5ne952BcMVg2r0ZlzZ0+cPBFCgPiikW+srf/bf/MzX/rCY8PxgL6hkuVOBPFLX3rswx/+2EMP3/ef/8iPrK6eGo6HoHlT
Zzi9crodyv1bj622coG8wqYtiX8TjBthOn7w3ru+8vhLpVYmSiUl29jcf+GljXc8fK407A9441rvxeev7/Qq37Lf9ejJB061LBxM
8ed35kynYP+hiqJJWl49fBGBpHlYrR6VbGhu5fy9CnewfnO0vT7T8mlT6Ov8m/bF2jrW9rqdxbtAxIDdvX1AvM9IRo2tTmdxcUER
o2gQbXSbj7znkTPnTget1CpDJJllWZ5lQvHei4gTcc6ZHjrV10tCMYRTZ86MhkOzePb8WTqJiMYI0ZMnV4oiA6xo5M9ffP7v/72/
/9zTzxW593mDkjvJPFxGZt6/99H3joYH/9v/9qH3Pvrowvy8WXQCR1jUwjd9KIu4nfEgaVMOm1kcZaWSzildtzt39dra9m5PJKcI
KGrSH+niqft+66mdT31x56mL1fpBZ9tmN3py7drafecWO42gFqeuHVMAehsDkFFSHWQUEUkmymmQrIAp/Qj5wqkLrc7c7s1r1t/t
NJ1BD70kjl9yX43sFtLF6Da2h4tn741Zu9erer3RQW8wNzdvEAIqpHMaI8SGNm7Otd/16Ls63XbUKmpQhCzzpvHS85c++Ruf+tjH
f/2jH/n4Zz77mWeffTrLshMnlkVEo9bdYKrqRM6dPeMc291WqWVEBNWJFY3cNOa5v7l24yd+4ieqqsqzzFTBnHBidEBGR+POzvZf
/qt/6eWrl37lQ7/8Xd/1e72TNJ1yIms3N200mM32ctvkJAnxWMNb/xsUoXknMfDS89dFmibehHB5r6+XXtq/vJ7tlyvqFs03IvPM
dcphNdvmmZOF6XgKQFMAepv2ZTA6igjqmBuD1m5lqIM/GSUfar50+h6fN3tba3qw1Wk4g4kl10TDV0cfghCX1O0Z4Fuzy2XWfeHa
QahaG7d2l5dXxPk00qIw1inRMWvl73zXO9utlmo0M6MVjeypJ578Z//0n//K/+9Djz/+lRvX1jY3tjfW1tfX1j7ysY+sra099OBD
3W43JuGt8fBndmfalVZHPiLJjUwcIP/LP/knjzz6jr////yfH3nkkU987FMIzosT1BtSQvZH/YjxX//x/+tP/dRPCeWhhx+MIQpA
MCuaV198Zjbb6eYDIkE3ZRKgVs/S0hgfCivm5+967sWtgwEgnj6SMGQa2yqLKl0QYOVpGSAW28XgofNt6Gj6Rv0dONN9h/8Q1c/R
XRoir1ImUUgJQcXlPmvAGMrKe5dG9LXzaFLT86vxzgkPLNIixZzr3LwexsNWFVg0mnnRgCGGKMLJzFuj6QP33TfXaUMjYU4cDP/y
n/+rv/f3/v5zzz4v8J3WbKNoF3k7yxrnzl/483/hzz/99FN/++/8D9euXSuywtERUItqIVoMh+K1ur4TAzPf+NJjX9nZP/jxn/hb
5+47+70/8B8tLi9Do6hKHfduBnqff+nxL88vz//X/5f/6tc+9pGDXk8cjQhGlzVOnjl/MFSgJcwBwKIhWk3l1yKYCCJrjXTm8Ys7
m/3W3ig3eEcBIlGVcVhZZWKEiXnTTAE4qClNbw9SPUpDmxZFUwB6WxyFGjR5bwBpBS5xQwaYmgbOL51D1jZz5XDQLDyFQnVUmtJU
8FVC25nKKrOMwbMSyv6gWt8uo+uYy1qzMxC3tbUzGo3SIjaopY3P3XP29KmTtApWiiip/8s/+sc//W9+GuIbzY6IJzPAgYTzTz/z
3I319f/pH/1PG9sb//Af/oP+fh90RlUXVSIkIgHKkVbCQAXts5/5zSqU49EYwMd+7RNrN687Z7CoKEMcx1DCojc3OBjc2t78w//7
H3KZPPv0c865aFZZqLSaWz4pzcVgedLoCyczcjEKaEJ2zK++eDP7f/30b/6bDz21ryulWz4YCC0zOBNEliWhkgkiATGh+WicW5xH
7im4zQ8gqU5sikFTAHp7MEB6OD6esCY1tSMCo2Yf+7Uv/uZnv7y7s02YM2tkmaildPSoqjCjfPXfYhSYozh6tfb19aGy2N/dVzPx
flSNDwYHrW4bAjCGOJpfmj1/z4VBNY4Q0Pks/1c/9ZPrOzf/3H/9Z+YWZkOMBmeaFiaNxmbR/uVf+uU8y/5vP/7Xn7349C/98i9Q
qIQde1/V5tKTkk/E7e/vX7t+bf3Gxl/8s3/pv/3Rv/o3/tqPixJUiJZxOLfcanR9GYZpD0lVF1YW7rrnrpeuvJyCeKKqUuH9wsqp
aM7RHMXoaOKB6BnEi1vc7c398seu/fOff3Gtf2L2zLuLhbNsLo+qRjBvBoM3ydRiSuyp3QrE6Hjy1Fm6VuVEHSgmFGEmzMlMxN0+
hJyeKQC9dduwiZCzxqBa0gnnss1bwxcurn34lz78E3/jb/zMv/rnN6687Jk056iSERnkq2svMAnMMldp3hu3dgbNUWjs7+6Kc865
3qDfmu1kjdxETTRr5g8+/JA5jdRg8Hnjy195/MVrl/7lz/7Lv/0Pf/zP/fk/XValHaNzxCgQq/RDv/KhH/5Tf+y7vuf3/upHfvWl
l1/yWZFsUhWMr6oWSAwGg4P9/SJrPvnYs7/8s78ahubpASmr8R/9Y3/o33343/zUz/1/H374vnHZn5ntzs8vAGi2W71+T5EkGqLU
ivCt+YpFjJ7MFGYumqixVeHkZ78y+l9/+qnPPIXo72N2ZlwWQV1/NFJSlYBTc5G59xmsigojIXLQ6xncM8+tPXNx11ybdA70hIhY
sogUwSv65emZAtA3+0s8cWU+Dg7OQeqw03qX10xrdRLzFy6txch2Mxtsb3/iVz+8cfOaOATGysFEIifo8wZuxgoGc9F1NnetV7WD
NlaWVhJlW4bQmumUWio1ws5duNCdmVE1IypqpeHf/fzP/d7v+84TF1YARAtq0XgImYSCJo7u6tUr0pQf/pM/fNDff+Irj3vvSZcg
MuWi3r4piCzLnHOmrlnMdJqLHg3Qw1yz2fwv/89/cfn08j3vuuvue84Nhwfve997lk8satS9g/2syBUWzVK+VyBUmiaN0rKohEKl
VRWrN7cXf/5jt37pU7t74Syzk5VmQQWQGGxQBteaUVkMWB3LiSjzgoyKSkGR0WAwHIzJ9pNPb/7Gp6+NBg2PZk7HFCjm1ETBFGoy
bcKmAPTWOWZ2pxV+A5WSdqHjhJWOIKrKX76y5nPnYA2XtbLs/NnTIVbRLHkf1vTyG/ztQCQrNLf3rQpFlrcazVYMIcTYarWyLNUO
dI38xKnVMlTpwYpzN27eePqZp7/yxBNrV9e+/Lkn/tU//8kiy8wioKPRoN/bH4z6SPGnZqjwbd/+gYXF+aeefmpclslQIy3kAAK4
CXOiithqN2dmZ83S/k49tCddfzD6mX/97w62Dz7zkc98/BMf68y3/rM//Z9SuL5268VLLy4vLU9obAMlGgajvqWsHbg8X6ziyd98
bPCTv3TpS8/HkK/Stxw0WctGtd39A4PPuiuan9LinBan1S2o+qSVGZfh1q1bMzOzAF22MAjNciQ5HMwFjRYqWCDVoFM1xpt7ppvQ
vxMAdIfCRAFH1jaDSvPJfFl8tnOr3Nk/YOYdM1PttIrVE0tqY5iJpvzCiav66+NQytUyNbFRhYNxpuIjNJreurW+vHKi3WwCiBYr
DaunV/NWXsVKTUl44cuXLwuzz33qsT/6+/+TahxCv8xdQyllNbzv4Qs/+l/+mYvPPv8v/tm/CmW5uLQIQafdnZtf2NjYGA6GjVbb
DEJRIPkLEQoS5iyi05p536PvvXL5F504M0ptay1Flv/Tf/LPPvQrH9rY3Njf3f3LP/bfvvs73gXg3/3sv9/b2XvowQdiMNIBmlIT
19cuN2Sc+4ZJ55lrg0984ZnLaxrcistaNAcxGp0Bwqi6vb09O9uWojuGmUZSnIhFBYUm6+trRbPZbBZVHAqEuflMYOMABMInftzV
wbRTEmgKQG9DmFIImTnXunTphSp4+AZJ6PDUiZV2s9AwxNda+ZsQTBXQQan9CHVZBMqq6vX7J6we6kSaZbJy6kRECKjgUjMYewc9
kUbhW/39KCaZa4MELM/9j//Ej73rdz/yA+X3fvzjv/aFzz/2jnc+lEoc57J+fy9UEWlDwJwYIUFpzg41t66K5Xd+zwc//usfbxbd
4Wi0tbnRaGROvDJGhGcvPruwMv/X/85//yP/xY8AeO7p5/7xP/jHH/zAt62eOBFCOZGeWdNJ3l3QUe/mTvYbX7j0pZd3Kj+b53Oi
nuZQd0ppJ4mbm5uq2unORmQllHQNc2JmiGbc2tw01eXFRYsmFKBqNHzRdCVCWitKwrBp3zUFoLcZ5mAiQU8ugA7041IuvXSTrqni
gEgLF86dIlVT/HDdtrzxW3C6APNx6UstKucVdZCxpDG9Y4S1Z2eLVrOKJaU2nBey0WjShPCZOMRYRyDDIN75DMDzFy9dv3FzaWXx
+37g+2HY2dnd2NjMskZKLE12PkYYxTHLEIGoNCKGUucXVv7wH/mjP/PT//aH/vAPVWH8uc99emdnuyiys6t3vffbHv3jf/KH3/Ge
hwBcu3L9R//sX/TI/5Mf/lM0IdRMYXQGJxIx84nfuvHMV17aGuRonnLmGNIiUAR1wu674Wi0s7OzsrLknYRKlfTixBxgcG5na3s4
GJ08edKJJLtVjaNTK90itxhKRAdVpZvGqU4B6K16ksnhnfoyMzVTq4fw5oT+ytVb6xs7UswaAKu6reKeC2dgcQJWX0v1T6VRDGbZ
aCiKhsGlQDKhS+WRxhgQZ+fmhc4QHakpFj7i3JlzQoQwynwDTBawRkEVqx/7K3/r27/zfb/x8d9YW7/1Y3/zr5295wyIj//6J9bX
b73z4fe1Gm0xxNR8AVApMO7YnlR7Fsd0DOxU1cz3ftfvHQ4GP/+L//4HfuB7/8e/97cXlxc7s52FlQVfeAAa9Dd+45N/46//+M0r
t/7mX/9bK4snqnHJFD5Eo5lntrHvP/FbNzM3a74Jy1WtBE3EpYVqIHWrG7c2i0YxOzejUMAE3tTGDELZ3d3f3z84vbraajaiKkmD
eqnuPrtq4cAYxZC0tlP0mQLQWw53FBAjxdEC0k5gsjt0VAhgFmICFAfAIULzFy/diOaQXMIsrpxcbHcL016dI2bu9VNVX0kC0Qym
lo1HWUSTlAzwvlg+uWI0QkxVhIvzc05cNEGKGwNiFS5cuHD+rvMvv3w56EjoIBRJ0ip/6eKlLz/2WGT5p/6zP/Ejf+7/COLWzc2f
/Ml/LZn/tm9/f97IQxUkhQ5BPELbNnDrt3zvBlBRYuFnYvvBoTz4R/7Q7z9//vS/+Bf/7w//2oe/87t+9+/5rt+zemZ1NB5funTp
k5/41G/91hfuv+/Bv/R3//L50+erUZkiC9VUaE5B8Tv9oNm8ikQ1ISIYwExExdGSqZIc7O9V1fjUmdM1dzbZDldxewf7u/u7KydX
8kZhqoQZJFTh1LKcOd1A3CCF9fK5AURMrJZNx/BTAHpLABAMYjAzJUWhZEbXAbyZWmJHJRHKZhoNcTTiSy/fzKSAGh2Mcvbs2czB
QiCDipqKmDtuDGSv1+Eh7VQrWEaF0yIXlHDOt/MWAKOA0m42uu323u5Oq9NwzhvMqIBk3n3v93z3T/7kT73joQefe+5i/2DofQ6g
1EGlo8VT83/mR/9Pf+bP/+d5Mx/1R3/1L//3X/7i43/g+37wB37f94cQUsmgNMNo1g6yrSdam0+0dNM1c42BMd8P/SiuZPbOd73z
7/7dv/Px3/j0Jz/1qY999NfHZRk0FI3GOx585L/5S3/l0UcfBTAcjzJOFr9ZZ3VQ/FPPPVfG4FxDHAyaNPBGo9QsfVmOtne2V1aW
i8LXav00eKM/2O/tbG+vnDxRNBpR1RGEwIwcvPOdy83GwIalMxBQY5q8weoKbAo/UwB6SzA8kggbNYA+Zt2DUfv6tfLWrf4omgpg
aDfy2U4zb8jsbGN+pnvp5svr/cL7lhPzjIX486fPSADNB+ZMbU39/k/2Za8nx5hEGNMYDHtnTp/b3I+jisL6U8l52ou78uLLvbL/
jkceiLFKbjpRMBwNP/jt3/70k1+5cfPGX/iv/our1649+fTT0XT1zPKj73vXd3/fd991/wUAezt7f+2v/Ngv/Nwvft93fv9f/LM/
muX5uAypq4ywwgb5wfP59hOLstnfWx/3/OzMgstitA0bXArt01tlR7LsD/6B7//e7/u+nf29fr8fVbvdmaXFE4CV45FNckVQa95p
JEVGo/Hlyy877yaO0DVLo8oQVMS8587eVqvTandamITJJoX8YNDbP9hbXlkuisK0Lo1gVOutnJB771mwcEXNROod6UPKznQKPlMA
essAEGqbLvMmrRc38k987trubmZaDCVTUgxiAbbjXGh1/Gy3e2t97+ZoJRgEZUfKs0ud9vypmO9BqioEtegP4wF56L3zujWQiRAh
DleWGlULNzeGKrMQ7Nzadnmj3W4b0Osf7PQ23/mBd9dLLkzJQWZQivtzf+5P/6//n3/69//RP/rjf/J/99d+/L+5cPeFucX5tD22
t733qd/49P/9f/4Hzzxz8T/9P/zIH/+jP9xstEZVtFpcG8WssBh66w576gfdxfZ4ZGCIZMFKxzdiuZO3TlaK0Xis9LOzcwvzSwaY
aqgq1fR4lDBVFYgY1FSA3GXPPf3c/t5+wzU0xNFwlOdZlue1+h3qnNvZ3oqhOnHqxMT2pMafXm9/MBguLy9651VNWOcLmVUuswt3
37WzN5zptB1HajqJf54yQFMAemtCEAmDM7Qee3zt2karmZ+QjPAUMRrMlFZVGvdH8txL61UZ263zjkAsR2F8eX/8//i5Lzxy//I7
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
EOF
cat > src/main/resources/assets/potatosword/models/item/oldgod.json << 'EOF'
{"parent": "item/generated", "textures": {"layer0": "potatosword:item/oldgod"}}
EOF

base64 -d > src/main/resources/assets/potatosword/textures/entity/spidey.png << 'EOF'
iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAAACXBIWXMAAAPoAAAD6AG1e1JrAAAEL0lEQVR4Xu2ZwW0UQRBFLSEI
gAMYfEJCIEQInAiDLHAAIHHiRghEQQgEgMSBCxciMfoWr/h8unt2x/bOeHe/9LTTXdW99Wva6/H65GRCHx+cXXw+fdJEsfP7D4fU
RrdVaTpRE0bcVt+lNJzIZN51OIgGqAlpHBSrTt5W5R1vkcYPqgEH/yOw9w2QwTzygHm9eh5jxVb/oz9l8Kbjizcoi6Kwx6ePioyD
54yMjlhlA2Tox9dvRasJm+RswuINaN25NPfr+89LONKMpxpAfs57fFUN+HL27BIVJ0NAE7wBmAat8fUYnGJVDaDwNOAmBWPiuQ6I
j1i8AfpVlYWDP9G1GMVljviIVTSAu+HFu4Grxkcs3oDUnbMXZaBFJXaU+QlN6lEbdaQc/6zxPXVdiXPlDWBTpxI7Uk7eZWDPEbVR
R5jPD1yh96jEuaIBbOrmRSV2pJw0Dr5vj9qoo1EDNqlvUtfRgBFecIvaqCPluHnfU02uxE0lw4lvevfl639wM+Q6edenyPVJGt52
XEZ7kgnMeRPc9L1Xby7xOfKyYIzpOaF1LTw31yeYmksZ7anVAMYYTzw/C3bTTq8BU/MaY4Z4jh1ixMtoT2luW7IJbgTzHnNouDfd
m5t7O7428eaU0Z7SEGRBCXn55kJvnCdgVLT2U9HszbViGElyPfl69bwy2hOLnU0bkHMgAzLNUeQ68xwvWjDvJ8pPT65PyCujPeVC
GBn0GCchkWEK13XGW5Dfmks8J1Fd5JXRnvIIMWajFsSUm28OenNOwFTBgoKhN+/kHqDayCmjPWE6SdPJVF4Wm/FEORjwfF17I33c
wvcQZbSn3GBbVCTXvCmFOz7na6fw/G3R2jLaE0U5vkELj7c+pFp5rXiOE2Ls4xAnR6+tnDLaE282FzfgBbWK8XhrnORezDP29Xol
x/PL6K7Em/fYVR2LaWRyFNsbjUyOYnsjjnqPvTGK0uBVaO3J3GqVn7qMnz/9+wUF1x73MWCyNbda+a8x/7XU+mvQ44z9GpM+v1rj
KE342M234rrmkbo2/KPe/FFHHfWfPrw9vxA1cWj69O79hTg036WDPwEH34Cj1iQecoQeZHwspmrVI7L/b09r/NG5Etcqf8af0wDM
g54WaYCoxLXK79Z1NEBrDqoBMot5XfsJ2KSBO1d+je3F8gdN4iciDW873rnhlEz7f2TADY/mMDWXKmQpYd5Jw72xctOQ/8z7SXE8
fynfpTS/LTQlSdOJzCuvCllK3M0kjSbkyYRfb9oAoTVL+S5RfOImk1EM+PYov0Fy86IKWUpZuNjEIDmciASjPVgr34v+MZTGKEyv
HGfmfUyOm4Y024K1asCi3wdgLsFsD/L8Ez3BbI4FzVr8BGTRN0k2RCzeAL8rWWDOt+J65cPNP/TIcXK9WOqzr0RRc5GJbEDPcGtc
hczUb3F+lBsIiCgUAAAAAElFTkSuQmCC
EOF

cat > src/main/resources/assets/potatosword/models/item/wand_fart.json << 'EOF'
{"gui_light":"front","textures":{"p":"potatosword:item/wand_palette","particle":"potatosword:item/wand_palette"},"elements":[{"from":[6.5,-2,6.5],"to":[9.5,-0.5,9.5],"faces":{"north":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"south":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"east":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"west":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"up":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"down":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"}}},{"from":[7,-0.5,7],"to":[9,5,9],"faces":{"north":{"uv":[4.5,0.5,7.5,3.5],"texture":"#p"},"south":{"uv":[4.5,0.5,7.5,3.5],"texture":"#p"},"east":{"uv":[4.5,0.5,7.5,3.5],"texture":"#p"},"west":{"uv":[4.5,0.5,7.5,3.5],"texture":"#p"},"up":{"uv":[4.5,0.5,7.5,3.5],"texture":"#p"},"down":{"uv":[4.5,0.5,7.5,3.5],"texture":"#p"}}},{"from":[6.6,5,6.6],"to":[9.4,6,9.4],"faces":{"north":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"south":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"east":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"west":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"up":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"down":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"}}},{"from":[7.3,6,7.3],"to":[8.7,12,8.7],"faces":{"north":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"},"south":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"},"east":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"},"west":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"},"up":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"},"down":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"}}},{"from":[6.9,12,6.9],"to":[9.1,13,9.1],"faces":{"north":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"south":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"east":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"west":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"up":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"down":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"}}},{"from":[6.85,1,6.85],"to":[9.15,1.5,9.15],"faces":{"north":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"south":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"east":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"west":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"up":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"down":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"}}},{"from":[6.85,2.5,6.85],"to":[9.15,3.0,9.15],"faces":{"north":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"south":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"east":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"west":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"up":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"down":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"}}},{"from":[6.85,4,6.85],"to":[9.15,4.5,9.15],"faces":{"north":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"south":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"east":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"west":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"up":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"down":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"}}},{"from":[6,13,6],"to":[10,17,10],"faces":{"north":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"south":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"east":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"west":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"up":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"down":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"}}},{"from":[4,14,7],"to":[7,17,10],"faces":{"north":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"},"south":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"},"east":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"},"west":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"},"up":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"},"down":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"}}},{"from":[9,15,5],"to":[12,18,8],"faces":{"north":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"},"south":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"},"east":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"},"west":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"},"up":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"},"down":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"}}},{"from":[9.5,13,9],"to":[12,15.5,11.5],"faces":{"north":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"south":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"east":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"west":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"up":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"down":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"}}},{"from":[6.8,17,6.8],"to":[9.2,19,9.2],"faces":{"north":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"south":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"east":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"west":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"up":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"down":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"}}},{"from":[6,19.5,7],"to":[7.5,21,8.5],"faces":{"north":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"south":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"east":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"west":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"up":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"down":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"}}},{"from":[10,20,8],"to":[11,21,9],"faces":{"north":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"},"south":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"},"east":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"},"west":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"},"up":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"},"down":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"}}}],"display":{"thirdperson_righthand":{"translation":[0,3,1],"scale":[0.75,0.75,0.75]},"thirdperson_lefthand":{"translation":[0,3,1],"scale":[0.75,0.75,0.75]},"firstperson_righthand":{"rotation":[0,-20,8],"translation":[1,3,0],"scale":[0.7,0.7,0.7]},"firstperson_lefthand":{"rotation":[0,20,-8],"translation":[1,3,0],"scale":[0.7,0.7,0.7]},"gui":{"rotation":[0,0,-40],"scale":[0.72,0.72,0.72]},"ground":{"translation":[0,2,0],"scale":[0.5,0.5,0.5]},"fixed":{"rotation":[0,0,-45],"scale":[0.8,0.8,0.8]}}}
EOF

cat > src/main/resources/data/potatosword/recipe/wand_fart.json << 'EOF'
{"type": "minecraft:crafting_shaped", "category": "misc", "pattern": ["  A", " S ", "G  "], "key": {"A": {"item": "minecraft:rotten_flesh"}, "S": {"item": "minecraft:stick"}, "G": {"item": "minecraft:gold_nugget"}}, "result": {"id": "potatosword:wand_fart", "count": 1}}
EOF

cat > src/main/resources/assets/potatosword/models/item/wand_pelmen.json << 'EOF'
{"gui_light":"front","textures":{"p":"potatosword:item/wand_palette","particle":"potatosword:item/wand_palette"},"elements":[{"from":[6.5,-2,6.5],"to":[9.5,-0.5,9.5],"faces":{"north":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"south":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"east":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"west":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"up":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"down":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"}}},{"from":[7,-0.5,7],"to":[9,5,9],"faces":{"north":{"uv":[4.5,0.5,7.5,3.5],"texture":"#p"},"south":{"uv":[4.5,0.5,7.5,3.5],"texture":"#p"},"east":{"uv":[4.5,0.5,7.5,3.5],"texture":"#p"},"west":{"uv":[4.5,0.5,7.5,3.5],"texture":"#p"},"up":{"uv":[4.5,0.5,7.5,3.5],"texture":"#p"},"down":{"uv":[4.5,0.5,7.5,3.5],"texture":"#p"}}},{"from":[6.6,5,6.6],"to":[9.4,6,9.4],"faces":{"north":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"south":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"east":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"west":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"up":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"down":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"}}},{"from":[7.3,6,7.3],"to":[8.7,12,8.7],"faces":{"north":{"uv":[0.5,0.5,3.5,3.5],"texture":"#p"},"south":{"uv":[0.5,0.5,3.5,3.5],"texture":"#p"},"east":{"uv":[0.5,0.5,3.5,3.5],"texture":"#p"},"west":{"uv":[0.5,0.5,3.5,3.5],"texture":"#p"},"up":{"uv":[0.5,0.5,3.5,3.5],"texture":"#p"},"down":{"uv":[0.5,0.5,3.5,3.5],"texture":"#p"}}},{"from":[6.9,12,6.9],"to":[9.1,13,9.1],"faces":{"north":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"south":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"east":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"west":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"up":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"down":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"}}},{"from":[6.85,1,6.85],"to":[9.15,1.5,9.15],"faces":{"north":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"south":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"east":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"west":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"up":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"down":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"}}},{"from":[6.85,2.5,6.85],"to":[9.15,3.0,9.15],"faces":{"north":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"south":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"east":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"west":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"up":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"down":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"}}},{"from":[6.85,4,6.85],"to":[9.15,4.5,9.15],"faces":{"north":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"south":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"east":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"west":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"up":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"down":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"}}},{"from":[4,13,6.5],"to":[12,16,9.5],"faces":{"north":{"uv":[0.5,12.5,3.5,15.5],"texture":"#p"},"south":{"uv":[0.5,12.5,3.5,15.5],"texture":"#p"},"east":{"uv":[0.5,12.5,3.5,15.5],"texture":"#p"},"west":{"uv":[0.5,12.5,3.5,15.5],"texture":"#p"},"up":{"uv":[0.5,12.5,3.5,15.5],"texture":"#p"},"down":{"uv":[0.5,12.5,3.5,15.5],"texture":"#p"}}},{"from":[5,16,7],"to":[11,17.5,9],"faces":{"north":{"uv":[0.5,12.5,3.5,15.5],"texture":"#p"},"south":{"uv":[0.5,12.5,3.5,15.5],"texture":"#p"},"east":{"uv":[0.5,12.5,3.5,15.5],"texture":"#p"},"west":{"uv":[0.5,12.5,3.5,15.5],"texture":"#p"},"up":{"uv":[0.5,12.5,3.5,15.5],"texture":"#p"},"down":{"uv":[0.5,12.5,3.5,15.5],"texture":"#p"}}},{"from":[6.5,17.5,7.5],"to":[9.5,18.5,8.5],"faces":{"north":{"uv":[0.5,12.5,3.5,15.5],"texture":"#p"},"south":{"uv":[0.5,12.5,3.5,15.5],"texture":"#p"},"east":{"uv":[0.5,12.5,3.5,15.5],"texture":"#p"},"west":{"uv":[0.5,12.5,3.5,15.5],"texture":"#p"},"up":{"uv":[0.5,12.5,3.5,15.5],"texture":"#p"},"down":{"uv":[0.5,12.5,3.5,15.5],"texture":"#p"}}},{"from":[3,13.5,7.5],"to":[4,15,8.5],"faces":{"north":{"uv":[0.5,12.5,3.5,15.5],"texture":"#p"},"south":{"uv":[0.5,12.5,3.5,15.5],"texture":"#p"},"east":{"uv":[0.5,12.5,3.5,15.5],"texture":"#p"},"west":{"uv":[0.5,12.5,3.5,15.5],"texture":"#p"},"up":{"uv":[0.5,12.5,3.5,15.5],"texture":"#p"},"down":{"uv":[0.5,12.5,3.5,15.5],"texture":"#p"}}},{"from":[12,13.5,7.5],"to":[13,15,8.5],"faces":{"north":{"uv":[0.5,12.5,3.5,15.5],"texture":"#p"},"south":{"uv":[0.5,12.5,3.5,15.5],"texture":"#p"},"east":{"uv":[0.5,12.5,3.5,15.5],"texture":"#p"},"west":{"uv":[0.5,12.5,3.5,15.5],"texture":"#p"},"up":{"uv":[0.5,12.5,3.5,15.5],"texture":"#p"},"down":{"uv":[0.5,12.5,3.5,15.5],"texture":"#p"}}},{"from":[6,15,9.5],"to":[7,16,10],"faces":{"north":{"uv":[8.5,12.5,11.5,15.5],"texture":"#p"},"south":{"uv":[8.5,12.5,11.5,15.5],"texture":"#p"},"east":{"uv":[8.5,12.5,11.5,15.5],"texture":"#p"},"west":{"uv":[8.5,12.5,11.5,15.5],"texture":"#p"},"up":{"uv":[8.5,12.5,11.5,15.5],"texture":"#p"},"down":{"uv":[8.5,12.5,11.5,15.5],"texture":"#p"}}},{"from":[9,15,9.5],"to":[10,16,10],"faces":{"north":{"uv":[8.5,12.5,11.5,15.5],"texture":"#p"},"south":{"uv":[8.5,12.5,11.5,15.5],"texture":"#p"},"east":{"uv":[8.5,12.5,11.5,15.5],"texture":"#p"},"west":{"uv":[8.5,12.5,11.5,15.5],"texture":"#p"},"up":{"uv":[8.5,12.5,11.5,15.5],"texture":"#p"},"down":{"uv":[8.5,12.5,11.5,15.5],"texture":"#p"}}},{"from":[7,13.7,9.5],"to":[9,14.4,10],"faces":{"north":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"south":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"east":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"west":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"up":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"down":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"}}}],"display":{"thirdperson_righthand":{"translation":[0,3,1],"scale":[0.75,0.75,0.75]},"thirdperson_lefthand":{"translation":[0,3,1],"scale":[0.75,0.75,0.75]},"firstperson_righthand":{"rotation":[0,-20,8],"translation":[1,3,0],"scale":[0.7,0.7,0.7]},"firstperson_lefthand":{"rotation":[0,20,-8],"translation":[1,3,0],"scale":[0.7,0.7,0.7]},"gui":{"rotation":[0,0,-40],"scale":[0.72,0.72,0.72]},"ground":{"translation":[0,2,0],"scale":[0.5,0.5,0.5]},"fixed":{"rotation":[0,0,-45],"scale":[0.8,0.8,0.8]}}}
EOF

cat > src/main/resources/data/potatosword/recipe/wand_pelmen.json << 'EOF'
{"type": "minecraft:crafting_shaped", "category": "misc", "pattern": ["  A", " S ", "G  "], "key": {"A": {"item": "minecraft:wheat"}, "S": {"item": "minecraft:stick"}, "G": {"item": "minecraft:gold_nugget"}}, "result": {"id": "potatosword:wand_pelmen", "count": 1}}
EOF

cat > src/main/resources/assets/potatosword/models/item/wand_chicken.json << 'EOF'
{"gui_light":"front","textures":{"p":"potatosword:item/wand_palette","particle":"potatosword:item/wand_palette"},"elements":[{"from":[6.5,-2,6.5],"to":[9.5,-0.5,9.5],"faces":{"north":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"south":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"east":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"west":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"up":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"down":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"}}},{"from":[7,-0.5,7],"to":[9,5,9],"faces":{"north":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"},"south":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"},"east":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"},"west":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"},"up":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"},"down":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"}}},{"from":[6.6,5,6.6],"to":[9.4,6,9.4],"faces":{"north":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"south":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"east":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"west":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"up":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"down":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"}}},{"from":[7.3,6,7.3],"to":[8.7,12,8.7],"faces":{"north":{"uv":[0.5,0.5,3.5,3.5],"texture":"#p"},"south":{"uv":[0.5,0.5,3.5,3.5],"texture":"#p"},"east":{"uv":[0.5,0.5,3.5,3.5],"texture":"#p"},"west":{"uv":[0.5,0.5,3.5,3.5],"texture":"#p"},"up":{"uv":[0.5,0.5,3.5,3.5],"texture":"#p"},"down":{"uv":[0.5,0.5,3.5,3.5],"texture":"#p"}}},{"from":[6.9,12,6.9],"to":[9.1,13,9.1],"faces":{"north":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"south":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"east":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"west":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"up":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"down":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"}}},{"from":[6.85,1,6.85],"to":[9.15,1.5,9.15],"faces":{"north":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"south":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"east":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"west":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"up":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"down":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"}}},{"from":[6.85,2.5,6.85],"to":[9.15,3.0,9.15],"faces":{"north":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"south":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"east":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"west":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"up":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"down":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"}}},{"from":[6.85,4,6.85],"to":[9.15,4.5,9.15],"faces":{"north":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"south":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"east":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"west":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"up":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"down":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"}}},{"from":[5.8,13,5.8],"to":[10.2,18,10.2],"faces":{"north":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"south":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"east":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"west":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"up":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"down":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"}}},{"from":[7,15,10.2],"to":[9,16.5,12],"faces":{"north":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"},"south":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"},"east":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"},"west":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"},"up":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"},"down":{"uv":[4.5,4.5,7.5,7.5],"texture":"#p"}}},{"from":[7.5,13.8,10.2],"to":[8.5,15,11],"faces":{"north":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"south":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"east":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"west":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"up":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"down":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"}}},{"from":[7.5,18,6.5],"to":[8.5,20,9.5],"faces":{"north":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"south":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"east":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"west":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"up":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"down":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"}}},{"from":[6.2,16.5,10],"to":[7,17.5,10.5],"faces":{"north":{"uv":[8.5,12.5,11.5,15.5],"texture":"#p"},"south":{"uv":[8.5,12.5,11.5,15.5],"texture":"#p"},"east":{"uv":[8.5,12.5,11.5,15.5],"texture":"#p"},"west":{"uv":[8.5,12.5,11.5,15.5],"texture":"#p"},"up":{"uv":[8.5,12.5,11.5,15.5],"texture":"#p"},"down":{"uv":[8.5,12.5,11.5,15.5],"texture":"#p"}}},{"from":[9,16.5,10],"to":[9.8,17.5,10.5],"faces":{"north":{"uv":[8.5,12.5,11.5,15.5],"texture":"#p"},"south":{"uv":[8.5,12.5,11.5,15.5],"texture":"#p"},"east":{"uv":[8.5,12.5,11.5,15.5],"texture":"#p"},"west":{"uv":[8.5,12.5,11.5,15.5],"texture":"#p"},"up":{"uv":[8.5,12.5,11.5,15.5],"texture":"#p"},"down":{"uv":[8.5,12.5,11.5,15.5],"texture":"#p"}}},{"from":[4.8,14,7],"to":[5.8,16.5,9],"faces":{"north":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"south":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"east":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"west":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"up":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"down":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"}}},{"from":[10.2,14,7],"to":[11.2,16.5,9],"faces":{"north":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"south":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"east":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"west":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"up":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"down":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"}}}],"display":{"thirdperson_righthand":{"translation":[0,3,1],"scale":[0.75,0.75,0.75]},"thirdperson_lefthand":{"translation":[0,3,1],"scale":[0.75,0.75,0.75]},"firstperson_righthand":{"rotation":[0,-20,8],"translation":[1,3,0],"scale":[0.7,0.7,0.7]},"firstperson_lefthand":{"rotation":[0,20,-8],"translation":[1,3,0],"scale":[0.7,0.7,0.7]},"gui":{"rotation":[0,0,-40],"scale":[0.72,0.72,0.72]},"ground":{"translation":[0,2,0],"scale":[0.5,0.5,0.5]},"fixed":{"rotation":[0,0,-45],"scale":[0.8,0.8,0.8]}}}
EOF

cat > src/main/resources/data/potatosword/recipe/wand_chicken.json << 'EOF'
{"type": "minecraft:crafting_shaped", "category": "misc", "pattern": ["  A", " S ", "G  "], "key": {"A": {"item": "minecraft:egg"}, "S": {"item": "minecraft:stick"}, "G": {"item": "minecraft:gold_nugget"}}, "result": {"id": "potatosword:wand_chicken", "count": 1}}
EOF

cat > src/main/resources/assets/potatosword/models/item/wand_sock.json << 'EOF'
{"gui_light":"front","textures":{"p":"potatosword:item/wand_palette","particle":"potatosword:item/wand_palette"},"elements":[{"from":[6.5,-2,6.5],"to":[9.5,-0.5,9.5],"faces":{"north":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"},"south":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"},"east":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"},"west":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"},"up":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"},"down":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"}}},{"from":[7,-0.5,7],"to":[9,5,9],"faces":{"north":{"uv":[8.5,12.5,11.5,15.5],"texture":"#p"},"south":{"uv":[8.5,12.5,11.5,15.5],"texture":"#p"},"east":{"uv":[8.5,12.5,11.5,15.5],"texture":"#p"},"west":{"uv":[8.5,12.5,11.5,15.5],"texture":"#p"},"up":{"uv":[8.5,12.5,11.5,15.5],"texture":"#p"},"down":{"uv":[8.5,12.5,11.5,15.5],"texture":"#p"}}},{"from":[6.6,5,6.6],"to":[9.4,6,9.4],"faces":{"north":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"},"south":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"},"east":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"},"west":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"},"up":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"},"down":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"}}},{"from":[7.3,6,7.3],"to":[8.7,12,8.7],"faces":{"north":{"uv":[4.5,0.5,7.5,3.5],"texture":"#p"},"south":{"uv":[4.5,0.5,7.5,3.5],"texture":"#p"},"east":{"uv":[4.5,0.5,7.5,3.5],"texture":"#p"},"west":{"uv":[4.5,0.5,7.5,3.5],"texture":"#p"},"up":{"uv":[4.5,0.5,7.5,3.5],"texture":"#p"},"down":{"uv":[4.5,0.5,7.5,3.5],"texture":"#p"}}},{"from":[6.9,12,6.9],"to":[9.1,13,9.1],"faces":{"north":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"},"south":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"},"east":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"},"west":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"},"up":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"},"down":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"}}},{"from":[6.85,1,6.85],"to":[9.15,1.5,9.15],"faces":{"north":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"},"south":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"},"east":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"},"west":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"},"up":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"},"down":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"}}},{"from":[6.85,2.5,6.85],"to":[9.15,3.0,9.15],"faces":{"north":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"},"south":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"},"east":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"},"west":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"},"up":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"},"down":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"}}},{"from":[6.85,4,6.85],"to":[9.15,4.5,9.15],"faces":{"north":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"},"south":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"},"east":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"},"west":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"},"up":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"},"down":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"}}},{"from":[6,15,7],"to":[9,20,9],"faces":{"north":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"south":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"east":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"west":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"up":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"down":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"}}},{"from":[6,13,7],"to":[9,15,9],"faces":{"north":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"south":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"east":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"west":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"up":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"down":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"}}},{"from":[9,13,7],"to":[12.5,15,9],"faces":{"north":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"south":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"east":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"west":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"up":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"down":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"}}},{"from":[5.9,18,6.9],"to":[9.1,19,9.1],"faces":{"north":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"south":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"east":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"west":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"up":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"down":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"}}},{"from":[11,13,6.9],"to":[12.6,15.1,9.1],"faces":{"north":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"},"south":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"},"east":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"},"west":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"},"up":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"},"down":{"uv":[12.5,8.5,15.5,11.5],"texture":"#p"}}},{"from":[11,16,8],"to":[12,17,9],"faces":{"north":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"south":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"east":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"west":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"up":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"down":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"}}},{"from":[12.5,18,7],"to":[13.5,19,8],"faces":{"north":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"south":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"east":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"west":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"up":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"down":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"}}},{"from":[4,19,8],"to":[5,20,9],"faces":{"north":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"south":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"east":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"west":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"up":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"down":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"}}}],"display":{"thirdperson_righthand":{"translation":[0,3,1],"scale":[0.75,0.75,0.75]},"thirdperson_lefthand":{"translation":[0,3,1],"scale":[0.75,0.75,0.75]},"firstperson_righthand":{"rotation":[0,-20,8],"translation":[1,3,0],"scale":[0.7,0.7,0.7]},"firstperson_lefthand":{"rotation":[0,20,-8],"translation":[1,3,0],"scale":[0.7,0.7,0.7]},"gui":{"rotation":[0,0,-40],"scale":[0.72,0.72,0.72]},"ground":{"translation":[0,2,0],"scale":[0.5,0.5,0.5]},"fixed":{"rotation":[0,0,-45],"scale":[0.8,0.8,0.8]}}}
EOF

cat > src/main/resources/data/potatosword/recipe/wand_sock.json << 'EOF'
{"type": "minecraft:crafting_shaped", "category": "misc", "pattern": ["  A", " S ", "G  "], "key": {"A": {"item": "minecraft:white_wool"}, "S": {"item": "minecraft:stick"}, "G": {"item": "minecraft:gold_nugget"}}, "result": {"id": "potatosword:wand_sock", "count": 1}}
EOF

cat > src/main/resources/assets/potatosword/models/item/wand_slipper.json << 'EOF'
{"gui_light":"front","textures":{"p":"potatosword:item/wand_palette","particle":"potatosword:item/wand_palette"},"elements":[{"from":[6.5,-2,6.5],"to":[9.5,-0.5,9.5],"faces":{"north":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"south":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"east":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"west":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"up":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"down":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"}}},{"from":[7,-0.5,7],"to":[9,5,9],"faces":{"north":{"uv":[4.5,0.5,7.5,3.5],"texture":"#p"},"south":{"uv":[4.5,0.5,7.5,3.5],"texture":"#p"},"east":{"uv":[4.5,0.5,7.5,3.5],"texture":"#p"},"west":{"uv":[4.5,0.5,7.5,3.5],"texture":"#p"},"up":{"uv":[4.5,0.5,7.5,3.5],"texture":"#p"},"down":{"uv":[4.5,0.5,7.5,3.5],"texture":"#p"}}},{"from":[6.6,5,6.6],"to":[9.4,6,9.4],"faces":{"north":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"south":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"east":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"west":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"up":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"down":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"}}},{"from":[7.3,6,7.3],"to":[8.7,12,8.7],"faces":{"north":{"uv":[0.5,0.5,3.5,3.5],"texture":"#p"},"south":{"uv":[0.5,0.5,3.5,3.5],"texture":"#p"},"east":{"uv":[0.5,0.5,3.5,3.5],"texture":"#p"},"west":{"uv":[0.5,0.5,3.5,3.5],"texture":"#p"},"up":{"uv":[0.5,0.5,3.5,3.5],"texture":"#p"},"down":{"uv":[0.5,0.5,3.5,3.5],"texture":"#p"}}},{"from":[6.9,12,6.9],"to":[9.1,13,9.1],"faces":{"north":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"south":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"east":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"west":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"up":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"down":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"}}},{"from":[6.85,1,6.85],"to":[9.15,1.5,9.15],"faces":{"north":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"south":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"east":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"west":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"up":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"down":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"}}},{"from":[6.85,2.5,6.85],"to":[9.15,3.0,9.15],"faces":{"north":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"south":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"east":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"west":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"up":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"down":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"}}},{"from":[6.85,4,6.85],"to":[9.15,4.5,9.15],"faces":{"north":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"south":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"east":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"west":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"up":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"down":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"}}},{"from":[5,13,7],"to":[11,21,8],"faces":{"north":{"uv":[0.5,8.5,3.5,11.5],"texture":"#p"},"south":{"uv":[0.5,8.5,3.5,11.5],"texture":"#p"},"east":{"uv":[0.5,8.5,3.5,11.5],"texture":"#p"},"west":{"uv":[0.5,8.5,3.5,11.5],"texture":"#p"},"up":{"uv":[0.5,8.5,3.5,11.5],"texture":"#p"},"down":{"uv":[0.5,8.5,3.5,11.5],"texture":"#p"}}},{"from":[4.8,12.8,6.6],"to":[11.2,21.2,7],"faces":{"north":{"uv":[8.5,12.5,11.5,15.5],"texture":"#p"},"south":{"uv":[8.5,12.5,11.5,15.5],"texture":"#p"},"east":{"uv":[8.5,12.5,11.5,15.5],"texture":"#p"},"west":{"uv":[8.5,12.5,11.5,15.5],"texture":"#p"},"up":{"uv":[8.5,12.5,11.5,15.5],"texture":"#p"},"down":{"uv":[8.5,12.5,11.5,15.5],"texture":"#p"}}},{"from":[5,17,8],"to":[11,18.5,10],"faces":{"north":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"south":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"east":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"west":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"up":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"down":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"}}},{"from":[5,17,8],"to":[6,18.5,11],"faces":{"north":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"south":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"east":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"west":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"up":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"down":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"}}},{"from":[10,17,8],"to":[11,18.5,11],"faces":{"north":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"south":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"east":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"west":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"up":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"down":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"}}},{"from":[7,18.5,9],"to":[9,20,10],"faces":{"north":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"south":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"east":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"west":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"up":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"down":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"}}}],"display":{"thirdperson_righthand":{"translation":[0,3,1],"scale":[0.75,0.75,0.75]},"thirdperson_lefthand":{"translation":[0,3,1],"scale":[0.75,0.75,0.75]},"firstperson_righthand":{"rotation":[0,-20,8],"translation":[1,3,0],"scale":[0.7,0.7,0.7]},"firstperson_lefthand":{"rotation":[0,20,-8],"translation":[1,3,0],"scale":[0.7,0.7,0.7]},"gui":{"rotation":[0,0,-40],"scale":[0.72,0.72,0.72]},"ground":{"translation":[0,2,0],"scale":[0.5,0.5,0.5]},"fixed":{"rotation":[0,0,-45],"scale":[0.8,0.8,0.8]}}}
EOF

cat > src/main/resources/data/potatosword/recipe/wand_slipper.json << 'EOF'
{"type": "minecraft:crafting_shaped", "category": "misc", "pattern": ["  A", " S ", "G  "], "key": {"A": {"item": "minecraft:leather"}, "S": {"item": "minecraft:stick"}, "G": {"item": "minecraft:gold_nugget"}}, "result": {"id": "potatosword:wand_slipper", "count": 1}}
EOF

cat > src/main/resources/assets/potatosword/models/item/wand_disco.json << 'EOF'
{"gui_light":"front","textures":{"p":"potatosword:item/wand_palette","particle":"potatosword:item/wand_palette"},"elements":[{"from":[6.5,-2,6.5],"to":[9.5,-0.5,9.5],"faces":{"north":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"south":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"east":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"west":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"up":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"down":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"}}},{"from":[7,-0.5,7],"to":[9,5,9],"faces":{"north":{"uv":[0.5,4.5,3.5,7.5],"texture":"#p"},"south":{"uv":[0.5,4.5,3.5,7.5],"texture":"#p"},"east":{"uv":[0.5,4.5,3.5,7.5],"texture":"#p"},"west":{"uv":[0.5,4.5,3.5,7.5],"texture":"#p"},"up":{"uv":[0.5,4.5,3.5,7.5],"texture":"#p"},"down":{"uv":[0.5,4.5,3.5,7.5],"texture":"#p"}}},{"from":[6.6,5,6.6],"to":[9.4,6,9.4],"faces":{"north":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"south":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"east":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"west":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"up":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"down":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"}}},{"from":[7.3,6,7.3],"to":[8.7,12,8.7],"faces":{"north":{"uv":[8.5,12.5,11.5,15.5],"texture":"#p"},"south":{"uv":[8.5,12.5,11.5,15.5],"texture":"#p"},"east":{"uv":[8.5,12.5,11.5,15.5],"texture":"#p"},"west":{"uv":[8.5,12.5,11.5,15.5],"texture":"#p"},"up":{"uv":[8.5,12.5,11.5,15.5],"texture":"#p"},"down":{"uv":[8.5,12.5,11.5,15.5],"texture":"#p"}}},{"from":[6.9,12,6.9],"to":[9.1,13,9.1],"faces":{"north":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"south":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"east":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"west":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"up":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"down":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"}}},{"from":[6.85,1,6.85],"to":[9.15,1.5,9.15],"faces":{"north":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"south":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"east":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"west":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"up":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"down":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"}}},{"from":[6.85,2.5,6.85],"to":[9.15,3.0,9.15],"faces":{"north":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"south":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"east":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"west":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"up":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"down":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"}}},{"from":[6.85,4,6.85],"to":[9.15,4.5,9.15],"faces":{"north":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"south":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"east":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"west":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"up":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"down":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"}}},{"from":[5.5,14,5.5],"to":[10.5,19,10.5],"faces":{"north":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"south":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"east":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"west":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"up":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"},"down":{"uv":[4.5,8.5,7.5,11.5],"texture":"#p"}}},{"from":[6.2,13.5,6.2],"to":[9.8,19.5,9.8],"faces":{"north":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"south":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"east":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"west":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"up":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"down":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"}}},{"from":[5.2,14.5,5.2],"to":[10.8,18.5,10.8],"faces":{"north":{"uv":[0.5,8.5,3.5,11.5],"texture":"#p"},"south":{"uv":[0.5,8.5,3.5,11.5],"texture":"#p"},"east":{"uv":[0.5,8.5,3.5,11.5],"texture":"#p"},"west":{"uv":[0.5,8.5,3.5,11.5],"texture":"#p"},"up":{"uv":[0.5,8.5,3.5,11.5],"texture":"#p"},"down":{"uv":[0.5,8.5,3.5,11.5],"texture":"#p"}},"rotation":{"angle":45,"axis":"y","origin":[8,16,8]}},{"from":[3,18,7.5],"to":[4,19,8.5],"faces":{"north":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"south":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"east":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"west":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"up":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"},"down":{"uv":[4.5,12.5,7.5,15.5],"texture":"#p"}}},{"from":[12,14,7.5],"to":[13,15,8.5],"faces":{"north":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"south":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"east":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"west":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"up":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"},"down":{"uv":[12.5,4.5,15.5,7.5],"texture":"#p"}}},{"from":[11.5,20,7.5],"to":[12.5,21,8.5],"faces":{"north":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"south":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"east":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"west":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"up":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"},"down":{"uv":[8.5,8.5,11.5,11.5],"texture":"#p"}}},{"from":[3.5,13,7.5],"to":[4.5,14,8.5],"faces":{"north":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"south":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"east":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"west":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"up":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"down":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"}}}],"display":{"thirdperson_righthand":{"translation":[0,3,1],"scale":[0.75,0.75,0.75]},"thirdperson_lefthand":{"translation":[0,3,1],"scale":[0.75,0.75,0.75]},"firstperson_righthand":{"rotation":[0,-20,8],"translation":[1,3,0],"scale":[0.7,0.7,0.7]},"firstperson_lefthand":{"rotation":[0,20,-8],"translation":[1,3,0],"scale":[0.7,0.7,0.7]},"gui":{"rotation":[0,0,-40],"scale":[0.72,0.72,0.72]},"ground":{"translation":[0,2,0],"scale":[0.5,0.5,0.5]},"fixed":{"rotation":[0,0,-45],"scale":[0.8,0.8,0.8]}}}
EOF

cat > src/main/resources/data/potatosword/recipe/wand_disco.json << 'EOF'
{"type": "minecraft:crafting_shaped", "category": "misc", "pattern": ["  A", " S ", "G  "], "key": {"A": {"item": "minecraft:note_block"}, "S": {"item": "minecraft:stick"}, "G": {"item": "minecraft:gold_nugget"}}, "result": {"id": "potatosword:wand_disco", "count": 1}}
EOF

cat > src/main/resources/assets/potatosword/models/item/wand_tiny.json << 'EOF'
{"gui_light":"front","textures":{"p":"potatosword:item/wand_palette","particle":"potatosword:item/wand_palette"},"elements":[{"from":[6.5,-2,6.5],"to":[9.5,-0.5,9.5],"faces":{"north":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"south":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"east":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"west":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"up":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"down":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"}}},{"from":[7,-0.5,7],"to":[9,5,9],"faces":{"north":{"uv":[0.5,0.5,3.5,3.5],"texture":"#p"},"south":{"uv":[0.5,0.5,3.5,3.5],"texture":"#p"},"east":{"uv":[0.5,0.5,3.5,3.5],"texture":"#p"},"west":{"uv":[0.5,0.5,3.5,3.5],"texture":"#p"},"up":{"uv":[0.5,0.5,3.5,3.5],"texture":"#p"},"down":{"uv":[0.5,0.5,3.5,3.5],"texture":"#p"}}},{"from":[6.6,5,6.6],"to":[9.4,6,9.4],"faces":{"north":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"south":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"east":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"west":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"up":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"down":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"}}},{"from":[7.3,6,7.3],"to":[8.7,12,8.7],"faces":{"north":{"uv":[0.5,12.5,3.5,15.5],"texture":"#p"},"south":{"uv":[0.5,12.5,3.5,15.5],"texture":"#p"},"east":{"uv":[0.5,12.5,3.5,15.5],"texture":"#p"},"west":{"uv":[0.5,12.5,3.5,15.5],"texture":"#p"},"up":{"uv":[0.5,12.5,3.5,15.5],"texture":"#p"},"down":{"uv":[0.5,12.5,3.5,15.5],"texture":"#p"}}},{"from":[6.9,12,6.9],"to":[9.1,13,9.1],"faces":{"north":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"south":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"east":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"west":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"up":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"down":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"}}},{"from":[6.85,1,6.85],"to":[9.15,1.5,9.15],"faces":{"north":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"south":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"east":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"west":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"up":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"down":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"}}},{"from":[6.85,2.5,6.85],"to":[9.15,3.0,9.15],"faces":{"north":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"south":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"east":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"west":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"up":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"down":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"}}},{"from":[6.85,4,6.85],"to":[9.15,4.5,9.15],"faces":{"north":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"south":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"east":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"west":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"up":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"down":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"}}},{"from":[7,13,7],"to":[9,15.5,9],"faces":{"north":{"uv":[0.5,12.5,3.5,15.5],"texture":"#p"},"south":{"uv":[0.5,12.5,3.5,15.5],"texture":"#p"},"east":{"uv":[0.5,12.5,3.5,15.5],"texture":"#p"},"west":{"uv":[0.5,12.5,3.5,15.5],"texture":"#p"},"up":{"uv":[0.5,12.5,3.5,15.5],"texture":"#p"},"down":{"uv":[0.5,12.5,3.5,15.5],"texture":"#p"}}},{"from":[4.8,15.5,4.8],"to":[11.2,17,11.2],"faces":{"north":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"south":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"east":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"west":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"up":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"down":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"}}},{"from":[5.8,17,5.8],"to":[10.2,18.2,10.2],"faces":{"north":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"south":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"east":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"west":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"up":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"down":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"}}},{"from":[7,18.2,7],"to":[9,19,9],"faces":{"north":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"south":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"east":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"west":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"up":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"},"down":{"uv":[8.5,4.5,11.5,7.5],"texture":"#p"}}},{"from":[5.5,17,9.5],"to":[6.8,18,10.4],"faces":{"north":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"south":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"east":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"west":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"up":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"down":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"}}},{"from":[9,16,10.9],"to":[10.2,17,11.4],"faces":{"north":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"south":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"east":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"west":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"up":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"down":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"}}},{"from":[7,18.2,7],"to":[8,19.2,8],"faces":{"north":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"south":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"east":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"west":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"up":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"},"down":{"uv":[12.5,12.5,15.5,15.5],"texture":"#p"}}}],"display":{"thirdperson_righthand":{"translation":[0,3,1],"scale":[0.75,0.75,0.75]},"thirdperson_lefthand":{"translation":[0,3,1],"scale":[0.75,0.75,0.75]},"firstperson_righthand":{"rotation":[0,-20,8],"translation":[1,3,0],"scale":[0.7,0.7,0.7]},"firstperson_lefthand":{"rotation":[0,20,-8],"translation":[1,3,0],"scale":[0.7,0.7,0.7]},"gui":{"rotation":[0,0,-40],"scale":[0.72,0.72,0.72]},"ground":{"translation":[0,2,0],"scale":[0.5,0.5,0.5]},"fixed":{"rotation":[0,0,-45],"scale":[0.8,0.8,0.8]}}}
EOF

cat > src/main/resources/data/potatosword/recipe/wand_tiny.json << 'EOF'
{"type": "minecraft:crafting_shaped", "category": "misc", "pattern": ["  A", " S ", "G  "], "key": {"A": {"item": "minecraft:red_mushroom"}, "S": {"item": "minecraft:stick"}, "G": {"item": "minecraft:gold_nugget"}}, "result": {"id": "potatosword:wand_tiny", "count": 1}}
EOF

base64 -d > src/main/resources/assets/potatosword/textures/item/wand_palette.png << 'EOF'
iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAB9ElEQVR4XlWSu24TQRiFz47X6zi+QRwFPGmQEHkCeAEKKh6AnpKa
glfgAWjoaahBQogCUUCDaEAIUGIlQuMkxEns9XVvRuefnc36SL/msv935szY3pP7eyvk2qhW8K1/iWmUyE7Nr+Dl8y5621W0OhWE
oxSfvxxhOM7QbSvpUdNlAhbhRZwKTNCpDNPEiSbthge/UfOLTZo0Arv289Gd7EZCwzEkQX+Qwncn83SnJLO3WiapxB6cxcU3irC7
hvfq8Uq6/14Y+fj01i6wKPW/f2AXqgpkMfD1rl236jC/T6EceG1TS5nh2mGFTDQREzMIpRDOoXstKELO5HJmoBsANkoFwCRL6KAp
CfTejoBOihDFkWaEJUV+DYH92lWUcL4W0bv3yb6B3wFm+wbvHmpp2PKB8wR4cfAI4ekcrZ267H98+wPLUYymZkxARWc2QTICgm2N
Y2PXhGmyeT0oYM7LiqcpfEJl3dR2TaNjALNFJODsIiraap0qJmYho2J0pnBJnGjEInzya1SYML4T51549GHV3Orgz88D2b/zZhfm
Xx+62ZX17dfP7F1VBVG0wOHh97XEysG9G10pzMfSYCb2D0GQIiz7+Rs5qcn5SOY0GpxYiKezaJJlKZLkKrbO36gwIMSTaSQJ6m0p
wjQhHAT2JyvLJfkPAAP1z3ml18MAAAAASUVORK5CYII=
EOF

cat > src/main/java/potatosword/Rofl.java << 'EOF'
package potatosword;

import java.util.*;
import net.fabricmc.fabric.api.event.lifecycle.v1.ServerTickEvents;
import net.minecraft.core.Registry;
import net.minecraft.core.particles.ParticleOptions;
import net.minecraft.core.particles.ParticleTypes;
import net.minecraft.core.registries.BuiltInRegistries;
import net.minecraft.network.chat.Component;
import net.minecraft.server.level.ServerLevel;
import net.minecraft.server.level.ServerPlayer;
import net.minecraft.sounds.SoundEvent;
import net.minecraft.sounds.SoundEvents;
import net.minecraft.sounds.SoundSource;
import net.minecraft.world.InteractionHand;
import net.minecraft.world.InteractionResultHolder;
import net.minecraft.world.effect.MobEffectInstance;
import net.minecraft.world.effect.MobEffects;
import net.minecraft.world.entity.*;
import net.minecraft.world.entity.ai.attributes.Attributes;
import net.minecraft.world.entity.animal.Chicken;
import net.minecraft.world.entity.decoration.ArmorStand;
import net.minecraft.world.entity.item.ItemEntity;
import net.minecraft.world.entity.npc.AbstractVillager;
import net.minecraft.world.entity.player.Player;
import net.minecraft.world.item.*;
import net.minecraft.world.level.Level;
import net.minecraft.world.phys.Vec3;

public class Rofl {
    public static final Item[] wands = new Item[7];
    static final String[] IDS = {"wand_fart", "wand_pelmen", "wand_chicken", "wand_sock", "wand_slipper",
        "wand_disco", "wand_tiny"};
    static final String[] SHOUTS = {"ПЕРДУС МАКСИМУС!", "ПЕЛЬМЕНУС АРМАГЕДДОН!", "КУРИЦУС ПРЕВРАЩАЙТУС!",
        "НОСКУС ВОНЮЧКУС!", "ШЛЁПУС ТАПКУС!", "ТАНЦУЛУС ОБЯЗАТЕЛЬУС!", "УМЕНЬШАЙТУС!"};
    static final int[] COOLDOWN = {40, 100, 40, 80, 40, 160, 40};
    static final Map<Mob, Integer> dancers = new HashMap<>();
    static final Random R = new Random();

    static void register() {
        for (int i = 0; i < wands.length; i++)
            wands[i] = Registry.register(BuiltInRegistries.ITEM, PotatoMod.id(IDS[i]), new Wand(i));
        ServerTickEvents.END_SERVER_TICK.register(server -> dancers.entrySet().removeIf(e -> {
            Mob m = e.getKey();
            int left = e.getValue() - 1;
            e.setValue(left);
            if (!m.isAlive()) return true;
            m.getNavigation().stop();
            m.setTarget(null);
            m.setYRot(m.getYRot() + 30);
            m.setYBodyRot(m.getYRot());
            m.setYHeadRot(m.getYRot());
            if (left % 12 == 0 && m.onGround()) push(m, 0, 0.45, 0);
            if (left % 5 == 0)
                particles((ServerLevel) m.level(), ParticleTypes.NOTE, m.position().add(0, m.getBbHeight() + 0.3, 0), 1, 0.3);
            return left <= 0;
        }));
    }

    static class Wand extends Item {
        final int spell;

        Wand(int spell) {
            super(new Item.Properties().stacksTo(1));
            this.spell = spell;
        }

        @Override
        public InteractionResultHolder<ItemStack> use(Level level, Player player, InteractionHand hand) {
            if (!level.isClientSide) cast((ServerPlayer) player, spell);
            player.getCooldowns().addCooldown(this, COOLDOWN[spell]);
            return InteractionResultHolder.sidedSuccess(player.getItemInHand(hand), level.isClientSide);
        }
    }

    static void sound(ServerPlayer p, SoundEvent s, float pitch) {
        p.level().playSound(null, p.getX(), p.getY(), p.getZ(), s, SoundSource.PLAYERS, 2f, pitch);
    }

    static void particles(ServerLevel level, ParticleOptions type, Vec3 at, int count, double spread) {
        level.sendParticles(type, at.x, at.y, at.z, count, spread, spread, spread, 0.02);
    }

    static void push(Entity e, double x, double y, double z) {
        e.setDeltaMovement(x, y, z);
        e.hurtMarked = true;
    }

    // жителей, прирученных зверей и игроков злые заклинания не трогают
    static boolean victim(LivingEntity e) {
        return !(e instanceof Player) && !(e instanceof ArmorStand) && !(e instanceof AbstractVillager)
            && !(e instanceof TamableAnimal pet && pet.isTame());
    }

    static List<LivingEntity> around(ServerPlayer p, double radius) {
        return p.serverLevel().getEntitiesOfClass(LivingEntity.class, p.getBoundingBox().inflate(radius),
            e -> e != p && e.isAlive() && victim(e));
    }

    static List<LivingEntity> ahead(ServerPlayer p) {
        List<LivingEntity> list = around(p, 20);
        list.removeIf(e -> e.getBoundingBox().getCenter().subtract(p.getEyePosition()).normalize()
            .dot(p.getLookAngle()) < 0.9 || !p.hasLineOfSight(e));
        return list;
    }

    static void cast(ServerPlayer p, int n) {
        ServerLevel level = p.serverLevel();
        p.displayClientMessage(Component.literal(SHOUTS[n]), true);
        Vec3 look = p.getLookAngle();
        if (n == 0) {
            sound(p, SoundEvents.PLAYER_BURP, 0.5f);
            sound(p, SoundEvents.GENERIC_EXPLODE.value(), 1.6f);
            particles(level, ParticleTypes.SNEEZE, p.position().add(0, 0.5, 0), 200, 1.5);
            for (LivingEntity e : around(p, 7)) {
                Vec3 away = e.position().subtract(p.position()).normalize();
                e.hurt(level.damageSources().indirectMagic(p, p), 10f);
                e.addEffect(new MobEffectInstance(MobEffects.POISON, 100, 1));
                push(e, away.x * 2.5, 1.0, away.z * 2.5);
            }
            p.addEffect(new MobEffectInstance(MobEffects.SLOW_FALLING, 120, 0));
            push(p, look.x * 1.5, 1.6, look.z * 1.5);
        }
        if (n == 1) {
            Vec3 aim = p.pick(40, 1f, false).getLocation();
            sound(p, SoundEvents.LIGHTNING_BOLT_THUNDER, 1.4f);
            for (int i = 0; i < 7; i++) {
                Vec3 at = aim.add(R.nextInt(9) - 4, 0.5, R.nextInt(9) - 4);
                level.explode(p, at.x, at.y, at.z, 3.5f, Level.ExplosionInteraction.NONE);
                ItemEntity pelmen = new ItemEntity(level, at.x, at.y + 6, at.z, new ItemStack(Items.BREAD));
                pelmen.setNeverPickUp();
                pelmen.addTag("adhd");
                level.addFreshEntity(pelmen);
            }
        }
        if (n == 2) {
            sound(p, SoundEvents.CHICKEN_HURT, 0.7f);
            for (LivingEntity e : ahead(p)) {
                if (!(e instanceof Mob) || e instanceof Chicken || e.getMaxHealth() > 100) continue;
                Chicken c = EntityType.CHICKEN.create(level);
                c.moveTo(e.getX(), e.getY(), e.getZ(), e.getYRot(), 0);
                c.setCustomName(Component.literal("Бывший " + e.getName().getString()));
                particles(level, ParticleTypes.POOF, e.position().add(0, 1, 0), 30, 0.5);
                e.discard();
                level.addFreshEntity(c);
            }
        }
        if (n == 3) {
            sound(p, SoundEvents.PANDA_SNEEZE, 0.6f);
            particles(level, ParticleTypes.ITEM_SLIME, p.position().add(0, 1, 0), 300, 4);
            for (LivingEntity e : around(p, 12)) {
                e.hurt(level.damageSources().indirectMagic(p, p), 20f);
                e.addEffect(new MobEffectInstance(MobEffects.WEAKNESS, 200, 2));
                e.addEffect(new MobEffectInstance(MobEffects.MOVEMENT_SLOWDOWN, 200, 3));
            }
        }
        if (n == 4) {
            sound(p, SoundEvents.SLIME_BLOCK_FALL, 0.5f);
            for (LivingEntity e : ahead(p)) {
                particles(level, ParticleTypes.EXPLOSION, e.position().add(0, 1, 0), 3, 0.3);
                e.hurt(level.damageSources().indirectMagic(p, p), 6f);
                push(e, look.x, 2.8, look.z);
            }
        }
        if (n == 5) {
            sound(p, SoundEvents.NOTE_BLOCK_PLING.value(), 1.2f);
            for (LivingEntity e : around(p, 16))
                if (e instanceof Mob m) dancers.put(m, 200);
        }
        if (n == 6) {
            sound(p, SoundEvents.PUFFER_FISH_BLOW_OUT, 1.8f);
            for (LivingEntity e : ahead(p)) {
                if (e.getMaxHealth() > 100) continue;
                e.getAttribute(Attributes.SCALE).setBaseValue(0.25);
                e.getAttribute(Attributes.MAX_HEALTH).setBaseValue(1);
                e.setHealth(1);
                particles(level, ParticleTypes.WITCH, e.position().add(0, 0.5, 0), 20, 0.3);
            }
        }
    }
}
EOF

cat > src/main/java/potatosword/Rescue.java << 'EOF'
package potatosword;

import java.util.*;
import net.fabricmc.fabric.api.entity.event.v1.ServerLivingEntityEvents;
import net.fabricmc.fabric.api.event.lifecycle.v1.ServerTickEvents;
import net.fabricmc.fabric.api.object.builder.v1.entity.FabricDefaultAttributeRegistry;
import net.minecraft.core.BlockPos;
import net.minecraft.core.Registry;
import net.minecraft.core.particles.ParticleTypes;
import net.minecraft.core.registries.BuiltInRegistries;
import net.minecraft.network.chat.Component;
import net.minecraft.server.level.ServerLevel;
import net.minecraft.server.level.ServerPlayer;
import net.minecraft.sounds.SoundEvents;
import net.minecraft.sounds.SoundSource;
import net.minecraft.world.InteractionHand;
import net.minecraft.world.damagesource.DamageSource;
import net.minecraft.world.damagesource.DamageTypes;
import net.minecraft.world.effect.MobEffectInstance;
import net.minecraft.world.effect.MobEffects;
import net.minecraft.world.entity.*;
import net.minecraft.world.item.Items;
import net.minecraft.world.level.Level;
import net.minecraft.world.phys.Vec3;

public class Rescue {
    static final double CHANCE = 0.5;
    static final Random R = new Random();
    static final Map<UUID, Spot> safe = new HashMap<>();
    public static EntityType<Hero> HERO;

    record Spot(ServerLevel level, Vec3 pos) { }

    public static class Hero extends PathfinderMob {
        public Hero(EntityType<? extends PathfinderMob> type, Level level) {
            super(type, level);
            setNoAi(true);
            setNoGravity(true);
            setInvulnerable(true);
        }

        @Override
        public void tick() {
            super.tick();
            if (level().isClientSide) return;
            ServerLevel level = (ServerLevel) level();
            if (tickCount > 60) {
                setPos(getX(), getY() + 0.35, getZ());
                level.sendParticles(ParticleTypes.CLOUD, getX(), getY(), getZ(), 6, 0.2, 0.1, 0.2, 0.02);
            }
            if (tickCount > 100) discard();
        }
    }

    static void register() {
        HERO = Registry.register(BuiltInRegistries.ENTITY_TYPE, PotatoMod.id("arkady"),
            EntityType.Builder.<Hero>of(Hero::new, MobCategory.MISC)
                .sized(0.6f, 1.8f).clientTrackingRange(10).noSave().build("arkady"));
        FabricDefaultAttributeRegistry.register(HERO, Mob.createMobAttributes());

        // запоминаем, где игрок в последний раз твёрдо стоял, на случай падения в бездну
        ServerTickEvents.END_SERVER_TICK.register(server -> {
            for (ServerPlayer p : server.getPlayerList().getPlayers())
                if (p.isAlive() && p.onGround() && !p.isInLava())
                    safe.put(p.getUUID(), new Spot(p.serverLevel(), p.position()));
        });
        ServerLivingEntityEvents.ALLOW_DEATH.register(Rescue::allowDeath);
    }

    // false = смерть отменяется
    static boolean allowDeath(LivingEntity entity, DamageSource source, float amount) {
        if (!(entity instanceof ServerPlayer p) || source.is(DamageTypes.GENERIC_KILL)) return true;
        boolean fellOut = source.is(DamageTypes.FELL_OUT_OF_WORLD);
        for (InteractionHand hand : InteractionHand.values())
            if (!fellOut && p.getItemInHand(hand).is(Items.TOTEM_OF_UNDYING)) return true;
        if (R.nextDouble() >= CHANCE) {
            p.displayClientMessage(Component.literal("Аркадий Паровозов не успел..."), false);
            return true;
        }

        p.setHealth(p.getMaxHealth());
        p.getFoodData().setFoodLevel(20);
        p.clearFire();
        p.setAirSupply(p.getMaxAirSupply());
        p.removeEffect(MobEffects.POISON);
        p.removeEffect(MobEffects.WITHER);
        p.addEffect(new MobEffectInstance(MobEffects.DAMAGE_RESISTANCE, 160, 4));
        p.addEffect(new MobEffectInstance(MobEffects.FIRE_RESISTANCE, 300, 0));
        p.addEffect(new MobEffectInstance(MobEffects.WATER_BREATHING, 300, 0));
        p.addEffect(new MobEffectInstance(MobEffects.SLOW_FALLING, 160, 0));

        if (fellOut || p.isInLava() || p.isInWall()) {
            Spot spot = safe.get(p.getUUID());
            ServerLevel to = spot != null ? spot.level() : p.server.overworld();
            BlockPos spawn = to.getSharedSpawnPos();
            Vec3 at = spot != null ? spot.pos() : Vec3.atBottomCenterOf(spawn);
            p.teleportTo(to, at.x, at.y + 1, at.z, p.getYRot(), p.getXRot());
        }
        p.setDeltaMovement(0, 0, 0);
        p.hurtMarked = true;
        p.fallDistance = 0;
        arrive(p);
        return false;
    }

    static void arrive(ServerPlayer p) {
        ServerLevel level = p.serverLevel();
        Vec3 look = Vec3.directionFromRotation(0, p.getYRot());
        Hero hero = HERO.create(level);
        float yaw = p.getYRot() + 180;
        hero.moveTo(p.getX() + look.x * 2, p.getY(), p.getZ() + look.z * 2, yaw, 0);
        hero.setYBodyRot(yaw);
        hero.setYHeadRot(yaw);
        hero.setCustomName(Component.literal("Аркадий Паровозов"));
        hero.setCustomNameVisible(true);
        hero.addTag("adhd");
        level.addFreshEntity(hero);
        level.sendParticles(ParticleTypes.EXPLOSION, hero.getX(), hero.getY() + 1, hero.getZ(), 4, 0.4, 0.4, 0.4, 0);
        level.playSound(null, p.blockPosition(), SoundEvents.BELL_BLOCK, SoundSource.PLAYERS, 2f, 1.3f);
        level.playSound(null, p.blockPosition(), SoundEvents.PLAYER_LEVELUP, SoundSource.PLAYERS, 1f, 1f);
        Control.title(p, "АРКАДИЙ ПАРОВОЗОВ!");
        p.displayClientMessage(Component.literal("Аркадий Паровозов: Успел! Больше так не падай."), false);
    }
}
EOF

cat > src/main/java/potatosword/HeroRenderer.java << 'EOF'
package potatosword;

import net.minecraft.client.model.PlayerModel;
import net.minecraft.client.model.geom.ModelLayers;
import net.minecraft.client.renderer.entity.EntityRendererProvider;
import net.minecraft.client.renderer.entity.MobRenderer;
import net.minecraft.resources.ResourceLocation;

public class HeroRenderer extends MobRenderer<Rescue.Hero, PlayerModel<Rescue.Hero>> {
    private static final ResourceLocation SKIN = PotatoMod.id("textures/entity/arkady.png");

    public HeroRenderer(EntityRendererProvider.Context context) {
        super(context, new PlayerModel<>(context.bakeLayer(ModelLayers.PLAYER), false), 0.5f);
    }

    @Override
    public ResourceLocation getTextureLocation(Rescue.Hero hero) {
        return SKIN;
    }
}
EOF

base64 -d > src/main/resources/assets/potatosword/textures/entity/arkady.png << 'EOF'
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
EOF

cat > src/main/java/potatosword/Patriot.java << 'EOF'
package potatosword;

import java.util.*;
import net.fabricmc.fabric.api.object.builder.v1.entity.FabricDefaultAttributeRegistry;
import net.minecraft.core.Registry;
import net.minecraft.core.particles.DustParticleOptions;
import net.minecraft.core.particles.ParticleTypes;
import net.minecraft.core.registries.BuiltInRegistries;
import net.minecraft.network.chat.Component;
import net.minecraft.server.level.ServerLevel;
import net.minecraft.server.level.ServerPlayer;
import net.minecraft.sounds.SoundEvents;
import net.minecraft.sounds.SoundSource;
import net.minecraft.world.entity.*;
import net.minecraft.world.entity.decoration.ArmorStand;
import net.minecraft.world.entity.player.Player;
import net.minecraft.world.level.Level;
import net.minecraft.world.level.levelgen.Heightmap;
import net.minecraft.world.phys.Vec3;
import org.joml.Vector3f;

public class Patriot {
    static final int LIFE = 600;        // сколько тиков он бушует (30 секунд)
    static final int EVERY = 6;         // выстрел раз в столько тиков
    static final double RANGE = 30;     // радиус поиска жертв
    static final float DAMAGE = 14f;
    static final float BLAST = 2.0f;    // сила взрыва в точке луча

    static final Random R = new Random();
    static Hero current;
    static EntityType<Hero> TYPE;

    static void register() {
        TYPE = Registry.register(BuiltInRegistries.ENTITY_TYPE, PotatoMod.id("patriot"),
            EntityType.Builder.<Hero>of(Hero::new, MobCategory.MISC)
                .sized(0.6f, 1.8f).eyeHeight(1.62f).clientTrackingRange(10).noSave().fireImmune().build("patriot"));
        FabricDefaultAttributeRegistry.register(TYPE, Mob.createMobAttributes());
    }

    // ивент: прилетает один, к случайному игроку
    static void event(List<ServerPlayer> players) {
        if (players.isEmpty()) return;
        if (Concert.time >= 0 || (current != null && current.isAlive())) return;
        ServerPlayer target = players.get(R.nextInt(players.size()));
        summon(target);
        for (ServerPlayer p : players) {
            if (p == target) continue;
            Control.title(p, "ПАТРИОТ ЗДЕСЬ");
            say(p, "Я прилетел. Прячьтесь.");
        }
    }

    static void stop() {
        if (current != null && current.isAlive()) current.leave();
        current = null;
    }

    static void summon(ServerPlayer p) {
        ServerLevel level = p.serverLevel();
        Hero hero = TYPE.create(level);
        if (hero == null) return;
        hero.owner = p.getUUID();
        hero.moveTo(p.getX(), p.getY() + 12, p.getZ(), p.getYRot(), 0);
        hero.setCustomName(Component.literal("Патриот"));
        hero.setCustomNameVisible(true);
        level.addFreshEntity(hero);
        current = hero;
        level.playSound(null, p.blockPosition(), SoundEvents.ENDER_DRAGON_GROWL, SoundSource.HOSTILE, 1f, 1.4f);
        Control.title(p, "ПАТРИОТ ЗДЕСЬ");
        say(p, "Я здесь лучший. Сейчас всё сожгу.");
    }

    static void say(ServerPlayer p, String text) {
        p.sendSystemMessage(Component.literal("<Патриот> " + text));
    }

    public static class Hero extends PathfinderMob {
        UUID owner;

        public Hero(EntityType<? extends PathfinderMob> type, Level level) {
            super(type, level);
            setNoAi(true);
            setNoGravity(true);
            setInvulnerable(true);
            noPhysics = true;
        }

        void leave() {
            if (level() instanceof ServerLevel level)
                level.sendParticles(ParticleTypes.EXPLOSION_EMITTER, getX(), getY() + 1, getZ(), 1, 0, 0, 0, 0);
            discard();
        }

        @Override
        public void tick() {
            super.tick();
            if (!(level() instanceof ServerLevel level)) return;
            ServerPlayer boss = owner == null ? null : level.getServer().getPlayerList().getPlayer(owner);
            if (boss == null || boss.serverLevel() != level || !boss.isAlive() || tickCount > LIFE) {
                if (boss != null) say(boss, "Мне тут надоело.");
                leave();
                return;
            }

            // летает кругами над тем, кто позвал
            double a = tickCount * 0.04;
            Vec3 goal = boss.position().add(Math.cos(a) * 7, 6 + Math.sin(a * 3), Math.sin(a) * 7);
            Vec3 step = goal.subtract(position()).scale(0.12);
            setPos(getX() + step.x, getY() + step.y, getZ() + step.z);

            if (tickCount > 20 && tickCount % EVERY == 0) shoot(level, boss);
        }

        private void shoot(ServerLevel level, ServerPlayer boss) {
            List<LivingEntity> targets = level.getEntitiesOfClass(LivingEntity.class, getBoundingBox().inflate(RANGE),
                e -> e != this && e != boss && e.isAlive() && !e.isInvulnerable() && !(e instanceof ArmorStand)
                    && !(e instanceof Player pl && (pl.isCreative() || pl.isSpectator())));

            Vec3 hit;
            Concert.Member star = Concert.next(level);
            if (star != null) {
                if (tickCount % 24 != 0) return;
                hit = star.position().add(0, 1, 0);
                star.vanish();
            } else if (!targets.isEmpty() && R.nextInt(4) != 0) {
                LivingEntity victim = targets.stream().min(Comparator.comparingDouble(this::distanceToSqr)).get();
                hit = victim.position().add(0, victim.getBbHeight() * 0.5, 0);
                victim.igniteForSeconds(8);
                victim.hurt(level.damageSources().mobAttack(this), DAMAGE);
            } else {
                // жжёт землю вокруг, но не под ногами у хозяина
                double angle = R.nextDouble() * Math.PI * 2, dist = 7 + R.nextInt(16);
                int x = (int) Math.floor(boss.getX() + Math.cos(angle) * dist);
                int z = (int) Math.floor(boss.getZ() + Math.sin(angle) * dist);
                hit = new Vec3(x + 0.5, level.getHeight(Heightmap.Types.MOTION_BLOCKING, x, z), z + 0.5);
            }

            // голова и тело поворачиваются на цель
            Vec3 aim = hit.subtract(getEyePosition());
            float yaw = (float) Math.toDegrees(Math.atan2(-aim.x, aim.z));
            float pitch = (float) -Math.toDegrees(Math.atan2(aim.y, Math.hypot(aim.x, aim.z)));
            setYRot(yaw);
            setYBodyRot(yaw);
            setYHeadRot(yaw);
            setXRot(pitch);

            Vec3 forward = Vec3.directionFromRotation(0, yaw);
            Vec3 right = new Vec3(-forward.z, 0, forward.x);
            DustParticleOptions red = new DustParticleOptions(new Vector3f(1f, 0.05f, 0.05f), 1.2f);
            for (double side : new double[] {-0.12, 0.12}) {
                Vec3 eye = getEyePosition().add(right.scale(side)).add(forward.scale(0.3));
                Vec3 line = hit.subtract(eye);
                int steps = Math.max(1, (int) (line.length() * 3));
                for (int i = 0; i <= steps; i++) {
                    Vec3 v = eye.add(line.scale(i / (double) steps));
                    level.sendParticles(red, v.x, v.y, v.z, 1, 0, 0, 0, 0);
                }
            }
            level.sendParticles(ParticleTypes.FLAME, hit.x, hit.y, hit.z, 20, 0.6, 0.4, 0.6, 0.05);
            level.playSound(null, hit.x, hit.y, hit.z, SoundEvents.GUARDIAN_ATTACK, SoundSource.HOSTILE, 1f, 2f);
            // взрыв с огнём; рядом с хозяином блоки не трогаем
            if (boss.position().distanceToSqr(hit) > 36)
                level.explode(this, hit.x, hit.y, hit.z, BLAST, true, Level.ExplosionInteraction.TNT);
        }
    }
}
EOF

cat > src/main/java/potatosword/PatriotRenderer.java << 'EOF'
package potatosword;

import net.minecraft.client.model.PlayerModel;
import net.minecraft.client.model.geom.ModelLayers;
import net.minecraft.client.renderer.entity.EntityRendererProvider;
import net.minecraft.client.renderer.entity.MobRenderer;
import net.minecraft.resources.ResourceLocation;

public class PatriotRenderer extends MobRenderer<Patriot.Hero, PlayerModel<Patriot.Hero>> {
    private static final ResourceLocation SKIN = PotatoMod.id("textures/entity/patriot.png");

    public PatriotRenderer(EntityRendererProvider.Context context) {
        super(context, new PlayerModel<>(context.bakeLayer(ModelLayers.PLAYER), false), 0.5f);
    }

    @Override
    public ResourceLocation getTextureLocation(Patriot.Hero hero) {
        return SKIN;
    }
}
EOF

base64 -d > src/main/resources/assets/potatosword/textures/entity/patriot.png << 'EOF'
iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAAACXBIWXMAAAPoAAAD6AG1e1JrAAAG
1klEQVR4Xu2aMagdRRSGQ4JCtBEkieQFmwiaKmIIUWIhWMQiaQwEyygPrYWkCBgtjIUSIRK10cKk
EAsrtYiljUQkmjYYLNJYPqIWFpqVb73/4X+Hmd299931Xp/54efMzpyZOf+Z2Xm7e9+WLT344YMX
mi5+fupkJ2OgDSDPKYbDmLj5xammi1lwZgw0wbs7d+4vlbuAWOaSVTkcxoSLLRGRnz77fJGlBJzf
tWe1VO5CnlMMhzHx+3dvN11E5IndjxaZE8CKn9+541usl8OhAsQyl6zK4TAmXGyJQxLQit21Z/Xs
9q3X/7jTNGe3b205KV+nrSsRzNP8/FE7n9twGBMutsSfPnmjFVoibTHQBnYAYoO3r0U5HMaE33Ml
IrKLMdAEs5wBJBrB2YbDmMiCM7PgzBhoA2Ae33WQunDYCL589bkG6m+rJsOqro+lPhq3jxFIBxi3
xHDoQY5XbBsJQhU+uOpoX/vsQpFD+vZxEuOoYB6PSbZt1MVrR440Jx8/HPbDF4+1ZSxib1+51Px1
9auWlKlzH++L9Ym6OIlxVOQ5182dA8/ir771SluGSoCuaetKgixtJdI2ibEXjFUqDwFzSbTK2GhU
kFhWF3Ktg6xZ+7U5fvRyKxhSpk7t+Kqfj4XNyfDytEJGQQ7Y729te215ifRbAouv+vlYsgiV9TI2
AlkUCMLJCmtlRYnTDtB19tMt4czJyHWL0h3IT2/Qk+CCM7NfHmcII5Blwcq2rY1z37ZtQa774nzw
gUPN97+sNbJexubxM2OgCk4/c7yB+/aeacdTXPDJe+/p7d+LHBCDilyHYwVPPXGx6WIePzMGqiAn
4Nh997ek71wSwKBOTaBJwrEC9VOgotfrT1ImbTFQBRqvtAOIMRxnhQIVlz0BvjirK49Mn4C1P+80
Z3asrBNdorIsf1nubbZ29tdKibmdPvl8KJ0ZeRynxsp0nxBag4TseehEkO2lLSbWEoA/Yrw/PLz/
5QiCcm5Xn4uXr7QWwWpTmTYX4yQ++WfSJr8QWkNOgMRrgr4EECRivB9b8s2HH1tH6tyHPvSl7Elw
8bQpLqf653pR8VAOoTV4AhQcj7qaoC8BX7/3TluvvpB7kf6Z7kMf9aVNSYBKqsZVvfoqPsWWSRs+
+IbQGhDC6mgSn4iyBu1LgPcnAQoS6wkVlQDGOHfu9UiCxFNHm2LJZIwsXKRNfiG0Bp2g3qlrB+jU
FZUAD4AE+HiUc8CegEuXLrTXiIaUqaONODQOZViKz+k+IbSGfLhMy5vXv/nnSdFWh8QocAVCYO5D
H/oi8saNHyMREq46ng/yhwzZHIvofiG0BgLhCYqgX9q9t7XvH326OX3gYFvWyjtbwROWEsB42gG+
+u7jCdDthGgJVx0iiGdWG0JrkBAlASKezrMkALGMVdoBSkotAdh8xhBLu9oz2hBag4sicChxlLP4
zN9u3YoVF+krsapTAkT60LcvAZwnmdSzOIo3kzb1DaE1IMI7E7x2AuUsGCpBlHMCuAdp0w6QJQG0
TZsA/NyqzNy1JNCGxTeE1iAxdJBwpwsX1QcqAX4IsfVKdB/6DEkAcxCHrMfFCku0kzb5hdDNAj67
t8k8cPDfE7dM2Zzrr0JDocMnKhaI/30CFnILLBIIbn8Sv32t3fqyPOjU4qJNvlH5XwUHHmK08rJ9
euQbFTXoz01U9CD/mYoGA4dm6XtAOEwBP+0pd618xiDfLiEl4P/xvkNtArDRYODA5AEoMxyWCQiZ
ZnWG7AASoHcA7OBX080CEsDjrl589Pi7tPo4MJw6aYccNndxF3ex+cDpvizP/gvBPF5+9CiqAzUa
NjvyxxPoH1D69OvjqX848XHCsQP6Hji3xE/zPSCLh/61JhwrqCVgmhgA4nl1joqNYJpbAgFOD36I
gJwA+iiRQ3cA2DQJIPHT7oC53wJd0Orklc/09we32Q9q9fuIbwRi8O8Bsl7GDnpTHIJSAvI7AMzC
Zd1H9FugRo0fgSRoB8h6eaZH/By4bE6ABOQk5H5dCeDNMSfQSRs+lCPAAljljXxPWAcF7N8CagnQ
a7AnIQuXVT9nqb+EQ/+5LQIcGxxAJQGlBOTAYa2/Cy+NUSM++EaAi0IpAaUVxEcnudOF5/5YqHF0
PeoO4IDQSUnZGU6GfDjNg8zFvdpn8Y1AFgXtAJFV5bDRz+v6nwOe6PyRGOJf+k1/Grso3YFSAgiO
JGibl8QrAaymHlxmsRHIopAT4GL1/C+xJcrHSdI4JPUInkmbEjuKbk0eFR3IghCrlfckQPdRUrwd
0k/1xAFVdiufCGSeUKajogMSJUq8k0Al2ikRTubN4+DrFqpvBDIj/gZmLyYFhc9jngAAAABJRU5E
rkJggg==
EOF

cat > src/main/java/potatosword/Concert.java << 'EOF'
package potatosword;

import java.util.*;
import net.fabricmc.fabric.api.event.lifecycle.v1.ServerLifecycleEvents;
import net.fabricmc.fabric.api.event.lifecycle.v1.ServerTickEvents;
import net.fabricmc.fabric.api.object.builder.v1.entity.FabricDefaultAttributeRegistry;
import net.minecraft.core.Registry;
import net.minecraft.core.particles.ParticleTypes;
import net.minecraft.core.registries.BuiltInRegistries;
import net.minecraft.network.chat.Component;
import net.minecraft.server.MinecraftServer;
import net.minecraft.server.level.ServerLevel;
import net.minecraft.server.level.ServerPlayer;
import net.minecraft.sounds.SoundEvent;
import net.minecraft.sounds.SoundEvents;
import net.minecraft.sounds.SoundSource;
import net.minecraft.world.entity.*;
import net.minecraft.world.level.Level;
import net.minecraft.world.level.levelgen.Heightmap;
import net.minecraft.world.phys.Vec3;

public class Concert {
    static final int LENGTH = 400; // концерт идёт 20 секунд
    static final String[] NAMES = {"Юи", "Мио", "Рицу", "Цумуги", "Адзуса"};
    // своя простая мелодия из нот нотного блока
    static final int[] TUNE = {6, 10, 13, 10, 15, 13, 10, 8, 6, 10, 13, 18, 15, 13, 10, 13};

    static final Random R = new Random();
    static final List<Member> band = new ArrayList<>();
    static EntityType<Member> TYPE;
    static UUID host;
    static int time = -1; // -1 = концерта нет

    public static class Member extends PathfinderMob {
        public Member(EntityType<? extends PathfinderMob> type, Level level) {
            super(type, level);
            setNoAi(true);
            setInvulnerable(true);
        }

        // исчезает в облачке дыма
        void vanish() {
            if (level() instanceof ServerLevel level) {
                level.sendParticles(ParticleTypes.POOF, getX(), getY() + 1, getZ(), 40, 0.3, 0.6, 0.3, 0.05);
                level.sendParticles(ParticleTypes.NOTE, getX(), getY() + 2, getZ(), 8, 0.4, 0.3, 0.4, 1);
            }
            band.remove(this);
            discard();
        }
    }

    static void register() {
        TYPE = Registry.register(BuiltInRegistries.ENTITY_TYPE, PotatoMod.id("musician"),
            EntityType.Builder.<Member>of(Member::new, MobCategory.MISC)
                .sized(0.6f, 1.8f).eyeHeight(1.62f).clientTrackingRange(10).noSave().fireImmune().build("musician"));
        FabricDefaultAttributeRegistry.register(TYPE, Mob.createMobAttributes());
        ServerTickEvents.END_SERVER_TICK.register(Concert::tick);
        ServerLifecycleEvents.SERVER_STARTING.register(server -> { band.clear(); time = -1; });
    }

    static void start(List<ServerPlayer> players) {
        if (players.isEmpty() || time >= 0) return;
        if (Patriot.current != null && Patriot.current.isAlive()) return;
        ServerPlayer p = players.get(R.nextInt(players.size()));
        ServerLevel level = p.serverLevel();
        Vec3 look = Vec3.directionFromRotation(0, p.getYRot());
        Vec3 right = new Vec3(-look.z, 0, look.x);
        float yaw = p.getYRot() + 180; // лицом к зрителю
        for (int i = 0; i < NAMES.length; i++) {
            Member m = TYPE.create(level);
            if (m == null) continue;
            Vec3 at = p.position().add(look.scale(i == 2 ? 12 : 9)).add(right.scale((i - 2) * 2.0));
            int x = (int) Math.floor(at.x), z = (int) Math.floor(at.z);
            m.moveTo(at.x, level.getHeight(Heightmap.Types.MOTION_BLOCKING_NO_LEAVES, x, z), at.z, yaw, 0);
            m.setYBodyRot(yaw);
            m.setYHeadRot(yaw);
            m.setCustomName(Component.literal(NAMES[i]));
            m.setCustomNameVisible(true);
            level.addFreshEntity(m);
            band.add(m);
        }
        host = p.getUUID();
        time = 0;
        for (ServerPlayer other : players) {
            Control.title(other, "КОНЦЕРТ Ho-kago Tea Time!");
        }
    }

    static void tick(MinecraftServer server) {
        if (time < 0) return;
        time++;
        band.removeIf(m -> m.isRemoved());
        ServerPlayer p = server.getPlayerList().getPlayer(host);
        if (time < LENGTH) {
            if (p == null || band.isEmpty()) { stop(); return; }
            if (time % 4 == 0) play();
        } else if (time == LENGTH) {
            if (p == null || band.isEmpty() || band.get(0).level() != p.serverLevel()) { stop(); return; }
            Patriot.summon(p);
            Patriot.say(p, "Концерт окончен.");
        } else if (band.isEmpty() || Patriot.current == null || !Patriot.current.isAlive()) {
            stop();
        }
    }

    private static void play() {
        int beat = time / 4;
        sound(beat % band.size(), SoundEvents.NOTE_BLOCK_GUITAR.value(), TUNE[beat % TUNE.length]);
        if (beat % 2 == 0) sound(0, SoundEvents.NOTE_BLOCK_BASS.value(), TUNE[(beat / 4 * 4) % TUNE.length]);
        sound(band.size() / 2, (beat % 2 == 0 ? SoundEvents.NOTE_BLOCK_BASEDRUM : SoundEvents.NOTE_BLOCK_SNARE).value(), 12);
        if (beat % 4 == 0) sound(band.size() - 1, SoundEvents.NOTE_BLOCK_PLING.value(), TUNE[beat % TUNE.length]);
    }

    private static void sound(int who, SoundEvent event, int note) {
        Member m = band.get(Math.min(who, band.size() - 1));
        ServerLevel level = (ServerLevel) m.level();
        level.playSound(null, m.blockPosition(), event, SoundSource.RECORDS, 2f, (float) Math.pow(2, (note - 12) / 12.0));
        level.sendParticles(ParticleTypes.NOTE, m.getX(), m.getY() + 2.4, m.getZ(), 0, note / 24.0, 0, 0, 1);
    }

    // кого Патриот бьёт следующим
    static Member next(ServerLevel level) {
        for (Member m : band) if (!m.isRemoved() && m.level() == level) return m;
        return null;
    }

    static void stop() {
        new ArrayList<>(band).forEach(Entity::discard);
        band.clear();
        time = -1;
    }
}
EOF

cat > src/main/java/potatosword/ConcertRenderer.java << 'EOF'
package potatosword;

import net.minecraft.client.model.PlayerModel;
import net.minecraft.client.model.geom.ModelLayers;
import net.minecraft.client.renderer.entity.EntityRendererProvider;
import net.minecraft.client.renderer.entity.MobRenderer;
import net.minecraft.resources.ResourceLocation;

public class ConcertRenderer extends MobRenderer<Concert.Member, PlayerModel<Concert.Member>> {
    // пока стандартные скины игры; замените на свои, если они есть
    private static final String[] SKINS = {"alex", "ari", "efe", "kai", "makena"};

    public ConcertRenderer(EntityRendererProvider.Context context) {
        super(context, new PlayerModel<>(context.bakeLayer(ModelLayers.PLAYER), false), 0.5f);
    }

    @Override
    public ResourceLocation getTextureLocation(Concert.Member member) {
        int i = java.util.Arrays.asList(Concert.NAMES).indexOf(member.getName().getString());
        return ResourceLocation.withDefaultNamespace("textures/entity/player/wide/" + SKINS[Math.max(0, i)] + ".png");
    }
}
EOF

cat > src/main/java/potatosword/SheepRevenge.java << 'EOF'
package potatosword;

import java.util.*;
import net.fabricmc.fabric.api.entity.event.v1.ServerLivingEntityEvents;
import net.fabricmc.fabric.api.event.lifecycle.v1.ServerLifecycleEvents;
import net.fabricmc.fabric.api.event.lifecycle.v1.ServerTickEvents;
import net.minecraft.core.BlockPos;
import net.minecraft.core.Direction;
import net.minecraft.network.chat.Component;
import net.minecraft.server.MinecraftServer;
import net.minecraft.server.level.ServerLevel;
import net.minecraft.server.level.ServerPlayer;
import net.minecraft.sounds.SoundEvent;
import net.minecraft.sounds.SoundEvents;
import net.minecraft.sounds.SoundSource;
import net.minecraft.world.effect.MobEffectInstance;
import net.minecraft.world.effect.MobEffects;
import net.minecraft.world.entity.Entity;
import net.minecraft.world.entity.EntityType;
import net.minecraft.world.entity.animal.Sheep;
import net.minecraft.world.entity.item.ItemEntity;
import net.minecraft.world.entity.vehicle.Boat;
import net.minecraft.world.item.DyeColor;
import net.minecraft.world.item.ItemStack;
import net.minecraft.world.level.block.Block;
import net.minecraft.world.level.block.Blocks;
import net.minecraft.world.level.block.piston.PistonBaseBlock;

public class SheepRevenge {
    static final double CHANCE = 0.5;
    static final int LENGTH = 400; // 20 секунд
    static final String JUDGE = "potato_judge";
    static final String JUDGE_NAME = "Судья Бяшка", JURY_NAME = "Присяжный", BRO_NAME = "Брат овцы";
    static final Random R = new Random();
    static final Block[] WOOL = {Blocks.RED_WOOL, Blocks.ORANGE_WOOL, Blocks.YELLOW_WOOL, Blocks.LIME_WOOL,
        Blocks.LIGHT_BLUE_WOOL, Blocks.BLUE_WOOL, Blocks.PURPLE_WOOL, Blocks.PINK_WOOL};
    static final String[] VERDICT = {"Слушается дело об ударе по овце.", "Свидетели: все овцы. Они всё видели.",
        "Защита говорит: бе-е-е. Отклонено.", "Приговор: ВИНОВЕН.", "Наказание: полёт в небо!"};
    static final Map<UUID, Revenge> active = new HashMap<>();

    static class Revenge {
        ServerLevel level;
        BlockPos center;
        Boat boat;
        int kind = -1, time;
        double ground;
        final List<Entity> extras = new ArrayList<>();
        final List<BlockPos> blocks = new ArrayList<>();
    }

    static void register() {
        ServerLivingEntityEvents.ALLOW_DAMAGE.register((entity, source, amount) -> {
            if (entity instanceof Sheep && !entity.getTags().contains(JUDGE)
                    && source.getEntity() instanceof ServerPlayer p
                    && !active.containsKey(p.getUUID()) && R.nextDouble() < CHANCE) {
                // сама месть начнётся на следующем тике
                active.put(p.getUUID(), new Revenge());
            }
            return true;
        });
        ServerTickEvents.END_SERVER_TICK.register(SheepRevenge::tick);
        ServerLifecycleEvents.SERVER_STARTING.register(server -> active.clear());
        ServerLifecycleEvents.SERVER_STOPPING.register(SheepRevenge::stop);
    }

    static void force(ServerPlayer p) {
        active.putIfAbsent(p.getUUID(), new Revenge());
    }

    static void tick(MinecraftServer server) {
        for (Iterator<Map.Entry<UUID, Revenge>> it = active.entrySet().iterator(); it.hasNext(); ) {
            Map.Entry<UUID, Revenge> e = it.next();
            ServerPlayer p = server.getPlayerList().getPlayer(e.getKey());
            Revenge r = e.getValue();
            boolean gone = p == null || !p.isAlive() || (r.level != null && p.serverLevel() != r.level);
            if (!gone && r.level == null) begin(p, r);
            else if (!gone) run(p, r);
            if (gone || r.time >= LENGTH) {
                finish(p, r);
                it.remove();
            }
        }
    }

    private static void begin(ServerPlayer p, Revenge r) {
        r.level = p.serverLevel();
        r.center = p.blockPosition();
        if (r.kind < 0) r.kind = R.nextInt(4);
        if (r.kind == 3) { brothers(p, r); return; }
        r.boat = EntityType.BOAT.create(r.level);
        r.boat.moveTo(r.center.getX() + 0.5, p.getY(), r.center.getZ() + 0.5, p.getYRot(), 0);
        r.level.addFreshEntity(r.boat);
        p.stopRiding();
        p.startRiding(r.boat, true);
        p.addEffect(new MobEffectInstance(MobEffects.DAMAGE_RESISTANCE, LENGTH + 100, 4, false, false));
        Control.title(p, "ОВЦА МСТИТ!");
        sound(r, SoundEvents.SHEEP_AMBIENT, 0.6f);

        if (r.kind == 0) { // суд
            for (int i = 0; i < 8; i++) {
                double a = i * Math.PI / 4;
                Sheep sheep = EntityType.SHEEP.create(r.level);
                sheep.moveTo(r.center.getX() + 0.5 + Math.cos(a) * 3.5, p.getY(), r.center.getZ() + 0.5 + Math.sin(a) * 3.5,
                    (float) Math.toDegrees(a) + 90, 0);
                sheep.setYHeadRot(sheep.getYRot());
                sheep.setYBodyRot(sheep.getYRot());
                sheep.setNoAi(true);
                sheep.setInvulnerable(true);
                sheep.setColor(i == 0 ? DyeColor.BLACK : DyeColor.WHITE);
                sheep.addTag(JUDGE);
                sheep.addTag(Control.TAG);
                sheep.setCustomName(Component.literal(i == 0 ? JUDGE_NAME : JURY_NAME));
                sheep.setCustomNameVisible(i == 0);
                r.level.addFreshEntity(sheep);
                r.extras.add(sheep);
            }
        } else if (r.kind == 1) { // шерстяная тюрьма
            for (int x = -2; x <= 2; x++)
                for (int z = -2; z <= 2; z++)
                    for (int y = 0; y <= 2; y++)
                        if (Math.max(Math.abs(x), Math.abs(z)) == 2)
                            place(r, r.center.offset(x, y, z), WOOL[R.nextInt(WOOL.length)]);
        } else { // поршни по кругу
            for (Direction side : Direction.Plane.HORIZONTAL) {
                BlockPos at = r.center.relative(side, 5).above();
                if (r.level.getBlockState(at).isAir()) {
                    r.level.setBlockAndUpdate(at, Blocks.PISTON.defaultBlockState()
                        .setValue(PistonBaseBlock.FACING, side.getOpposite()));
                    r.blocks.add(at);
                }
            }
        }
    }

    private static void run(ServerPlayer p, Revenge r) {
        r.time++;
        if (r.kind == 3) { beat(p, r); return; }
        boolean flying = r.kind == 0 && r.time >= 300;
        // из лодки не вылезти
        if (!flying && !r.boat.isRemoved() && p.getVehicle() != r.boat) p.startRiding(r.boat, true);
        if (r.time % 30 == 0) sound(r, SoundEvents.SHEEP_AMBIENT, 0.6f + R.nextFloat() * 0.8f);

        if (r.kind == 0) {
            if (r.time % 60 == 0 && r.time <= 300)
                p.sendSystemMessage(Component.literal("<Судья Бяшка> " + VERDICT[r.time / 60 - 1]));
            if (r.time == 300) {
                p.stopRiding();
                r.boat.discard();
                p.addEffect(new MobEffectInstance(MobEffects.LEVITATION, 80, 6));
                p.addEffect(new MobEffectInstance(MobEffects.SLOW_FALLING, 500, 0));
            }
        } else if (r.kind == 1) {
            if (r.time % 10 == 0) {
                for (BlockPos at : r.blocks) r.level.setBlockAndUpdate(at, WOOL[R.nextInt(WOOL.length)].defaultBlockState());
                sound(r, SoundEvents.NOTE_BLOCK_PLING.value(), 0.7f + R.nextFloat());
            }
        } else if (r.time % 8 == 0 && !r.blocks.isEmpty()) {
            BlockPos from = r.blocks.get(R.nextInt(r.blocks.size()));
            ItemEntity wool = new ItemEntity(r.level, from.getX() + 0.5, from.getY() + 1.2, from.getZ() + 0.5,
                new ItemStack(WOOL[R.nextInt(WOOL.length)]));
            wool.setNeverPickUp();
            wool.setDeltaMovement((p.getX() - wool.getX()) * 0.12, 0.25, (p.getZ() - wool.getZ()) * 0.12);
            wool.addTag(Control.TAG);
            r.level.addFreshEntity(wool);
            r.extras.add(wool);
            sound(r, SoundEvents.PISTON_EXTEND, 1f);
        }
    }

    static void sendBrothers(ServerPlayer p) {
        Revenge r = new Revenge();
        r.kind = 3;
        active.putIfAbsent(p.getUUID(), r);
    }

    // три чёрных брата на двух ногах
    private static void brothers(ServerPlayer p, Revenge r) {
        r.ground = p.getY();
        for (int i = 0; i < 3; i++) {
            double a = i * Math.PI * 2 / 3;
            Sheep sheep = EntityType.SHEEP.create(r.level);
            sheep.moveTo(p.getX() + Math.cos(a) * 7, r.ground, p.getZ() + Math.sin(a) * 7, 0, 0);
            sheep.setNoAi(true);
            sheep.setInvulnerable(true);
            sheep.setColor(DyeColor.BLACK);
            sheep.addTag(JUDGE);
            sheep.addTag(Control.TAG);
            sheep.setCustomName(Component.literal(BRO_NAME));
            sheep.setCustomNameVisible(true);
            r.level.addFreshEntity(sheep);
            r.extras.add(sheep);
        }
        Control.title(p, "ЗА БРАТА!");
        p.sendSystemMessage(Component.literal("<Брат овцы> Это ты нашу сестру обидел?"));
        sound(r, SoundEvents.SHEEP_AMBIENT, 0.5f);
    }

    private static void beat(ServerPlayer p, Revenge r) {
        if (p.onGround()) r.ground = p.getY();
        for (int i = 0; i < r.extras.size(); i++) {
            Entity sheep = r.extras.get(i);
            double dx = p.getX() - sheep.getX(), dz = p.getZ() - sheep.getZ();
            double far = Math.hypot(dx, dz);
            float yaw = (float) Math.toDegrees(Math.atan2(-dx, dz));
            sheep.setYRot(yaw);
            sheep.setYHeadRot(yaw);
            sheep.setYBodyRot(yaw);
            if (far > 1.4) {
                sheep.setPos(sheep.getX() + dx / far * 0.22, r.ground, sheep.getZ() + dz / far * 0.22);
            } else if ((r.time + i * 5) % 15 == 0) {
                // пинок; до смерти не добивают
                if (p.getHealth() > 4f) p.hurt(r.level.damageSources().mobAttack((Sheep) sheep), 2f);
                p.knockback(0.5, -dx, -dz);
                p.hurtMarked = true;
                r.level.playSound(null, p.blockPosition(), SoundEvents.PLAYER_ATTACK_KNOCKBACK, SoundSource.HOSTILE, 1f, 1f);
            }
        }
        if (r.time % 30 == 0) sound(r, SoundEvents.SHEEP_AMBIENT, 0.5f);
        if (r.time >= 200) {
            p.sendSystemMessage(Component.literal("<Брат овцы> Ещё раз тронешь наших - вернёмся."));
            r.time = LENGTH;
        }
    }

    private static void place(Revenge r, BlockPos at, Block block) {
        // ставим только в воздух, чтобы не портить постройки
        if (!r.level.getBlockState(at).isAir()) return;
        r.level.setBlockAndUpdate(at, block.defaultBlockState());
        r.blocks.add(at);
    }

    private static void sound(Revenge r, SoundEvent event, float pitch) {
        r.level.playSound(null, r.center, event, SoundSource.PLAYERS, 2f, pitch);
    }

    private static void finish(ServerPlayer p, Revenge r) {
        if (r.level == null) return;
        for (BlockPos at : r.blocks) r.level.setBlockAndUpdate(at, Blocks.AIR.defaultBlockState());
        r.extras.forEach(Entity::discard);
        if (r.boat == null) return;
        if (p != null) p.stopRiding();
        r.boat.discard();
    }

    static void stop(MinecraftServer server) {
        active.forEach((id, r) -> finish(server.getPlayerList().getPlayer(id), r));
        active.clear();
    }
}
EOF

cat > src/main/java/potatosword/StandingSheepRenderer.java << 'EOF'
package potatosword;

import com.mojang.blaze3d.vertex.PoseStack;
import com.mojang.math.Axis;
import net.minecraft.client.model.QuadrupedModel;
import net.minecraft.client.model.SheepFurModel;
import net.minecraft.client.model.SheepModel;
import net.minecraft.client.model.geom.ModelLayers;
import net.minecraft.client.model.geom.ModelPart;
import net.minecraft.client.renderer.MultiBufferSource;
import net.minecraft.client.renderer.entity.EntityRendererProvider;
import net.minecraft.client.renderer.entity.RenderLayerParent;
import net.minecraft.client.renderer.entity.SheepRenderer;
import net.minecraft.client.renderer.entity.layers.RenderLayer;
import net.minecraft.resources.ResourceLocation;
import net.minecraft.world.entity.animal.Sheep;

public class StandingSheepRenderer extends SheepRenderer {
    static final float ANGLE = 80f; // насколько овца поднимается на задние лапы

    static boolean standing(Sheep sheep) {
        if (!sheep.hasCustomName()) return false;
        String name = sheep.getName().getString();
        return name.equals(SheepRevenge.JUDGE_NAME) || name.equals(SheepRevenge.JURY_NAME)
            || name.equals(SheepRevenge.BRO_NAME);
    }

    // задние лапы остаются на земле, передние вытянуты вперёд, голова смотрит прямо
    static void pose(Sheep sheep, ModelPart head, ModelPart rightHind, ModelPart leftHind,
                     ModelPart rightFront, ModelPart leftFront) {
        if (!standing(sheep)) return;
        float up = (float) Math.toRadians(ANGLE);
        head.xRot += up;
        rightHind.xRot = up + (float) Math.cos(sheep.walkAnimation.position() * 0.66f) * sheep.walkAnimation.speed();
        leftHind.xRot = up - (float) Math.cos(sheep.walkAnimation.position() * 0.66f) * sheep.walkAnimation.speed();
        rightFront.xRot = up - 0.9f;
        leftFront.xRot = up - 0.9f;
    }

    static class Body extends SheepModel<Sheep> {
        Body(ModelPart root) {
            super(root);
        }

        @Override
        public void setupAnim(Sheep sheep, float swing, float amount, float age, float yaw, float pitch) {
            super.setupAnim(sheep, swing, amount, age, yaw, pitch);
            pose(sheep, head, rightHindLeg, leftHindLeg, rightFrontLeg, leftFrontLeg);
        }
    }

    static class Fur extends SheepFurModel<Sheep> {
        Fur(ModelPart root) {
            super(root);
        }

        @Override
        public void setupAnim(Sheep sheep, float swing, float amount, float age, float yaw, float pitch) {
            super.setupAnim(sheep, swing, amount, age, yaw, pitch);
            pose(sheep, head, rightHindLeg, leftHindLeg, rightFrontLeg, leftFrontLeg);
        }
    }

    static class Wool extends RenderLayer<Sheep, SheepModel<Sheep>> {
        private static final ResourceLocation TEXTURE =
            ResourceLocation.withDefaultNamespace("textures/entity/sheep/sheep_fur.png");
        private final Fur fur;

        Wool(RenderLayerParent<Sheep, SheepModel<Sheep>> parent, ModelPart root) {
            super(parent);
            fur = new Fur(root);
        }

        @Override
        public void render(PoseStack pose, MultiBufferSource buffer, int light, Sheep sheep, float swing,
                           float amount, float partial, float age, float yaw, float pitch) {
            if (sheep.isSheared() || sheep.isInvisible()) return;
            coloredCutoutModelCopyLayerRender(getParentModel(), fur, TEXTURE, pose, buffer, light, sheep,
                swing, amount, age, yaw, pitch, partial, Sheep.getColor(sheep.getColor()));
        }
    }

    public StandingSheepRenderer(EntityRendererProvider.Context context) {
        super(context);
        model = new Body(context.bakeLayer(ModelLayers.SHEEP));
        layers.clear();
        addLayer(new Wool(this, context.bakeLayer(ModelLayers.SHEEP_FUR)));
    }

    @Override
    protected void setupRotations(Sheep sheep, PoseStack pose, float bob, float bodyRot, float partial, float scale) {
        super.setupRotations(sheep, pose, bob, bodyRot, partial, scale);
        if (!standing(sheep)) return;
        // поворот вокруг бёдер
        pose.translate(0f, 0.75f, 0.44f);
        pose.mulPose(Axis.XP.rotationDegrees(ANGLE));
        pose.translate(0f, -0.75f, -0.44f);
    }
}
EOF

mkdir -p src/main/resources/assets/potatosword/blockstates src/main/resources/assets/potatosword/models/block src/main/resources/assets/potatosword/textures/block src/main/resources/assets/potatosword/textures/entity src/main/resources/assets/potatosword/textures/item src/main/resources/assets/potatosword/models/item

cat > src/main/java/potatosword/Office.java << 'EOF'
package potatosword;

import java.util.*;
import net.fabricmc.fabric.api.event.lifecycle.v1.ServerLifecycleEvents;
import net.fabricmc.fabric.api.event.lifecycle.v1.ServerTickEvents;
import net.fabricmc.fabric.api.event.player.UseBlockCallback;
import net.fabricmc.fabric.api.networking.v1.ServerPlayConnectionEvents;
import net.fabricmc.fabric.api.object.builder.v1.entity.FabricDefaultAttributeRegistry;
import net.minecraft.core.BlockPos;
import net.minecraft.core.Registry;
import net.minecraft.core.component.DataComponents;
import net.minecraft.core.particles.ParticleTypes;
import net.minecraft.core.registries.BuiltInRegistries;
import net.minecraft.network.chat.Component;
import net.minecraft.server.MinecraftServer;
import net.minecraft.server.level.ServerLevel;
import net.minecraft.server.level.ServerPlayer;
import net.minecraft.sounds.SoundEvents;
import net.minecraft.world.InteractionHand;
import net.minecraft.world.InteractionResult;
import net.minecraft.world.effect.MobEffectInstance;
import net.minecraft.world.effect.MobEffects;
import net.minecraft.world.entity.Entity;
import net.minecraft.world.entity.EntityType;
import net.minecraft.world.entity.Mob;
import net.minecraft.world.entity.MobCategory;
import net.minecraft.world.entity.ai.attributes.Attributes;
import net.minecraft.world.item.BlockItem;
import net.minecraft.world.item.Item;
import net.minecraft.world.item.ItemStack;
import net.minecraft.world.item.Items;
import net.minecraft.world.level.GameType;
import net.minecraft.world.level.block.Block;
import net.minecraft.world.level.block.Blocks;
import net.minecraft.world.level.block.state.BlockBehaviour;
import net.minecraft.world.level.block.state.BlockState;
import net.minecraft.world.phys.Vec3;

public class Office {
    static final String TAG = "potato_office";
    static final String DOC = "Документ";
    static final String COFFEE = "Кофе для начальника";
    static final int W = 20, D = 15, FLOOR = 280;
    static final Random R = new Random();

    static Item fork;
    static Block computer;
    public static EntityType<Clerk> CLERK;

    enum Station { PRINTER, SHREDDER, TOILET, PC, COFFEE_MACHINE, COOLER, MICROWAVE, FRIDGE, VENDING, BUTTON, EXIT }

    static class Shift {
        ServerLevel level;
        Vec3 pos;
        float yaw, pitch;
        GameType mode;
        int printed, shredded, scrubbed, report, coffee, button;
    }

    static final Map<UUID, Shift> shifts = new HashMap<>();
    static final Set<UUID> resume = new HashSet<>();
    static final Set<UUID> atPc = new HashSet<>();
    static final Map<BlockPos, Station> stations = new HashMap<>();
    static BlockPos origin;
    static int ticks;

    static final String[] CHATTER = {"Начальник: это нужно было вчера!", "Принтер: замятие бумаги в лотке 7",
        "Объявление: кто съел чужие пельмени?", "Начальник: задержитесь на пять минуточек",
        "Бухгалтерия: отчёт сдан не тем шрифтом", "Планёрка о планёрке начнётся через минуту"};
    static final String[] GOSSIP = {"Говорят, начальник по ночам сам чистит унитаз ложкой",
        "Слышал? Принтер подал на отпуск", "Зарплату обещали в изумрудах. Или в картошке",
        "Степлер из отдела кадров никто не видел с марта"};
    static final String[] PHRASES = {"Коллега, у вас есть минутка? А час?", "Я тут с понедельника. Какого года?",
        "Мой галстук на лбу повышает продуктивность", "Хррм. Отправьте мне это письмом",
        "Я не сплю, я моргаю долго", "Квартальный отчёт сам себя не нарисует"};

    static void register() {
        fork = Registry.register(BuiltInRegistries.ITEM, PotatoMod.id("fork"), new Item(new Item.Properties().stacksTo(1)));
        computer = Registry.register(BuiltInRegistries.BLOCK, PotatoMod.id("computer"),
            new Block(BlockBehaviour.Properties.of().strength(-1.0f, 3600000.0f).lightLevel(state -> 10)));
        Registry.register(BuiltInRegistries.ITEM, PotatoMod.id("computer"), new BlockItem(computer, new Item.Properties()));
        CLERK = Registry.register(BuiltInRegistries.ENTITY_TYPE, PotatoMod.id("clerk"),
            EntityType.Builder.<Clerk>of(Clerk::new, MobCategory.MISC)
                .sized(0.6f, 1.95f).clientTrackingRange(10).noSave().build("clerk"));
        FabricDefaultAttributeRegistry.register(CLERK, Mob.createMobAttributes().add(Attributes.MOVEMENT_SPEED, 0.5));

        ServerTickEvents.END_SERVER_TICK.register(Office::tick);
        ServerLifecycleEvents.SERVER_STARTING.register(server -> {
            shifts.clear();
            resume.clear();
            atPc.clear();
            stations.clear();
            origin = null;
        });
        ServerLifecycleEvents.SERVER_STOPPING.register(Office::stopAll);
        // вышел посреди смены: при возвращении смена начнётся заново
        ServerPlayConnectionEvents.DISCONNECT.register((handler, server) -> {
            if (shifts.containsKey(handler.player.getUUID())) {
                resume.add(handler.player.getUUID());
                end(handler.player, false);
            }
        });
        ServerPlayConnectionEvents.JOIN.register((handler, sender, server) -> {
            ServerPlayer p = handler.player;
            if (resume.remove(p.getUUID())) {
                server.execute(() -> start(p));
            } else if (p.getTags().contains(TAG)) { // игра упала во время смены
                p.removeTag(TAG);
                p.setGameMode(GameType.SURVIVAL);
                ServerLevel home = server.overworld();
                BlockPos spawn = home.getSharedSpawnPos();
                p.teleportTo(home, spawn.getX() + 0.5, spawn.getY() + 1, spawn.getZ() + 0.5, 0, 0);
            }
        });
        UseBlockCallback.EVENT.register((player, world, hand, hit) -> {
            if (world.isClientSide || !(player instanceof ServerPlayer p)) return InteractionResult.PASS;
            Shift s = shifts.get(p.getUUID());
            if (s == null) return InteractionResult.PASS;
            Station station = stations.get(hit.getBlockPos());
            if (station == null) return InteractionResult.PASS;
            if (hand == InteractionHand.MAIN_HAND) use(p, s, station, hit.getBlockPos());
            return InteractionResult.SUCCESS;
        });
    }

    static boolean active() {
        return !shifts.isEmpty();
    }

    static void say(ServerPlayer p, String text) {
        p.displayClientMessage(Component.literal(text), true);
    }

    static ItemStack named(Item item, String name) {
        ItemStack stack = new ItemStack(item);
        stack.set(DataComponents.CUSTOM_NAME, Component.literal(name));
        return stack;
    }

    static boolean is(ItemStack stack, String name) {
        Component custom = stack.get(DataComponents.CUSTOM_NAME);
        return custom != null && custom.getString().equals(name);
    }

    static int count(ServerPlayer p, String name) {
        int total = 0;
        for (int i = 0; i < p.getInventory().getContainerSize(); i++) {
            ItemStack stack = p.getInventory().getItem(i);
            if (is(stack, name)) total += stack.getCount();
        }
        return total;
    }

    static void give(ServerPlayer p, ItemStack stack) {
        if (!p.getInventory().add(stack)) p.drop(stack, false);
    }

    // ---------- начало и конец смены ----------
    static void start(ServerPlayer p) {
        if (shifts.containsKey(p.getUUID()) || !p.isAlive() || p.isSpectator()) return;
        ServerLevel level = p.server.overworld();
        Shift s = new Shift();
        s.level = p.serverLevel();
        s.pos = p.position();
        s.yaw = p.getYRot();
        s.pitch = p.getXRot();
        s.mode = p.gameMode.getGameModeForPlayer();
        Control.stopTok(p);
        Extras.cure(p);
        p.stopRiding();
        boolean first = origin == null;
        if (first) {
            origin = new BlockPos(p.getBlockX(), FLOOR, p.getBlockZ());
            build(level);
        }
        shifts.put(p.getUUID(), s);
        p.addTag(TAG);
        p.setGameMode(GameType.ADVENTURE);
        enter(p);
        if (first) populate(level);
        give(p, named(fork, "Служебная вилка"));
        Control.title(p, "СМЕНА В ОФИСЕ");
        p.displayClientMessage(Component.literal("Пока не сделаешь все дела, домой не пойдёшь!"), false);
        sync(p, s);
    }

    static void enter(ServerPlayer p) {
        p.teleportTo(p.server.overworld(), origin.getX() - 16.5, origin.getY() + 1, origin.getZ() + 0.5, -90, 0);
        p.fallDistance = 0;
    }

    static void end(ServerPlayer p, boolean done) {
        Shift s = shifts.remove(p.getUUID());
        if (s == null) return;
        atPc.remove(p.getUUID());
        for (int i = 0; i < p.getInventory().getContainerSize(); i++) {
            ItemStack stack = p.getInventory().getItem(i);
            if (stack.is(fork) || is(stack, DOC) || is(stack, COFFEE)) stack.setCount(0);
        }
        p.removeTag(TAG);
        p.setGameMode(s.mode);
        p.removeEffect(MobEffects.DAMAGE_RESISTANCE);
        p.teleportTo(s.level, s.pos.x, s.pos.y, s.pos.z, s.yaw, s.pitch);
        p.fallDistance = 0;
        Control.send(p, new TokPayload(Control.OFFICE, 0, 0, 0));
        if (done) {
            give(p, new ItemStack(Items.EMERALD, 16));
            p.giveExperiencePoints(100);
            Control.title(p, "СМЕНА ОКОНЧЕНА!");
            p.displayClientMessage(Component.literal("Зарплата: 16 изумрудов и 100 опыта"), false);
            Extras.sound(p, SoundEvents.PLAYER_LEVELUP);
        }
        if (shifts.isEmpty()) demolish(p.server.overworld());
    }

    static void stopAll(MinecraftServer server) {
        resume.clear();
        for (ServerPlayer p : List.copyOf(server.getPlayerList().getPlayers())) end(p, false);
    }

    static void check(ServerPlayer p, Shift s) {
        sync(p, s);
        if (s.printed >= 3 && s.shredded >= 3 && s.scrubbed >= 10 && s.report > 0 && s.coffee > 0) end(p, true);
    }

    static void sync(ServerPlayer p, Shift s) {
        Control.send(p, new TokPayload(Control.OFFICE, s.printed + s.shredded * 16 + s.scrubbed * 256,
            s.report + s.coffee * 2, 1));
    }

    static void reportDone(ServerPlayer p) {
        Shift s = shifts.get(p.getUUID());
        if (s == null || !atPc.remove(p.getUUID())) return;
        s.report = 1;
        say(p, "Отчёт отправлен. Его никто не прочитает!");
        Extras.sound(p, SoundEvents.EXPERIENCE_ORB_PICKUP);
        check(p, s);
    }

    // ---------- задания и приколы ----------
    static void use(ServerPlayer p, Shift s, Station station, BlockPos pos) {
        ItemStack hand = p.getMainHandItem();
        ServerLevel level = p.serverLevel();
        switch (station) {
            case PRINTER -> {
                if (count(p, DOC) >= 3) {
                    say(p, "Хватит бумаги, иди к шредеру");
                    return;
                }
                give(p, named(Items.PAPER, DOC));
                s.printed = Math.min(3, s.printed + 1);
                say(p, "Бззз... документ распечатан " + s.printed + "/3");
                Extras.sound(p, SoundEvents.BOOK_PAGE_TURN);
            }
            case SHREDDER -> {
                if (!is(hand, DOC)) {
                    say(p, "Возьми документ в руку");
                    return;
                }
                hand.shrink(1);
                s.shredded = Math.min(3, s.shredded + 1);
                say(p, "Хрум! Уничтожено " + s.shredded + "/3");
                Extras.sound(p, SoundEvents.GRINDSTONE_USE);
                level.sendParticles(ParticleTypes.POOF, pos.getX() + 0.5, pos.getY() + 1.2, pos.getZ() + 0.5, 20, 0.3, 0.2, 0.3, 0.05);
            }
            case TOILET -> {
                if (!hand.is(fork)) {
                    say(p, "Унитаз чистят только служебной вилкой!");
                    return;
                }
                if (s.scrubbed >= 10) {
                    say(p, "Унитаз уже сияет");
                    return;
                }
                s.scrubbed++;
                say(p, "Шкряб-шкряб вилкой " + s.scrubbed + "/10");
                Extras.sound(p, SoundEvents.BRUSH_GENERIC);
                level.sendParticles(ParticleTypes.SPLASH, pos.getX() + 0.5, pos.getY() + 1.1, pos.getZ() + 0.5, 30, 0.2, 0.1, 0.2, 0.1);
            }
            case PC -> {
                if (s.report > 0) {
                    say(p, "Отчёт уже сдан. Открыт пасьянс");
                    return;
                }
                atPc.add(p.getUUID());
                Control.send(p, new TokPayload(Control.OFFICE_PC, 0, 0, 0));
                return;
            }
            case COFFEE_MACHINE -> {
                if (s.coffee > 0 || count(p, COFFEE) > 0) {
                    say(p, "Кофемашина: хватит");
                    return;
                }
                give(p, named(Items.HONEY_BOTTLE, COFFEE));
                say(p, "Кофе готов. Неси начальнику (кликни по нему)");
                Extras.sound(p, SoundEvents.BREWING_STAND_BREW);
            }
            case COOLER -> say(p, GOSSIP[R.nextInt(GOSSIP.length)]);
            case MICROWAVE -> {
                say(p, "Кто-то греет рыбу...");
                p.addEffect(new MobEffectInstance(MobEffects.CONFUSION, 120, 0));
            }
            case FRIDGE -> say(p, "Чей-то йогурт. Подписано: НЕ ТРОГАТЬ, СЧИТАЛ ЛОЖКИ");
            case VENDING -> {
                if (p.getInventory().countItem(Items.BREAD) < 3) give(p, new ItemStack(Items.BREAD));
                say(p, "Автомат выдал вчерашнюю булку");
            }
            case BUTTON -> {
                if (s.button++ < 3) {
                    say(p, "НЕ НАЖИМАТЬ! ...ну всё, куриный отдел вышел на работу");
                    for (int i = 0; i < 4; i++) Control.spawn(p, EntityType.CHICKEN, "Стажёр", 1);
                } else {
                    say(p, "Кнопка обиделась");
                }
            }
            case EXIT -> {
                say(p, "Куда собрался? Сначала дела!");
                Extras.sound(p, SoundEvents.VILLAGER_NO);
            }
        }
        check(p, s);
    }

    static void clerk(ServerPlayer p, Clerk clerk) {
        Shift s = shifts.get(p.getUUID());
        Extras.sound(p, SoundEvents.VILLAGER_AMBIENT);
        if (s != null && clerk.getTags().contains("potato_boss")) {
            ItemStack hand = p.getMainHandItem();
            if (s.coffee == 0 && is(hand, COFFEE)) {
                hand.shrink(1);
                s.coffee = 1;
                say(p, "Начальник: холодный. Но засчитано");
                check(p, s);
            } else {
                say(p, s.coffee > 0 ? "Начальник: работайте, работайте" : "Начальник: где мой кофе?!");
            }
            return;
        }
        say(p, "Клерк: " + PHRASES[R.nextInt(PHRASES.length)]);
    }

    static void tick(MinecraftServer server) {
        if (shifts.isEmpty() || ++ticks % 5 != 0) return;
        for (ServerPlayer p : List.copyOf(server.getPlayerList().getPlayers())) {
            if (!shifts.containsKey(p.getUUID()) || !p.isAlive()) continue;
            boolean inside = p.serverLevel() == server.overworld()
                && Math.abs(p.getX() - origin.getX() - 0.5) < W + 0.8
                && Math.abs(p.getZ() - origin.getZ() - 0.5) < D + 0.8
                && p.getY() > FLOOR && p.getY() < FLOOR + 5;
            if (!inside) {
                enter(p);
                say(p, "Побег из офиса не удался");
            }
            p.addEffect(new MobEffectInstance(MobEffects.DAMAGE_RESISTANCE, 40, 4, false, false));
            p.addEffect(new MobEffectInstance(MobEffects.SATURATION, 10, 0, false, false));
            if (ticks % 400 == 0) p.displayClientMessage(Component.literal(CHATTER[R.nextInt(CHATTER.length)]), false);
        }
    }

    // ---------- стройка ----------
    static void set(ServerLevel level, int x, int y, int z, BlockState state) {
        level.setBlock(origin.offset(x, y, z), state, 18);
    }

    static void set(ServerLevel level, int x, int y, int z, Block block) {
        set(level, x, y, z, block.defaultBlockState());
    }

    static void station(ServerLevel level, int x, int y, int z, Block block, Station station) {
        set(level, x, y, z, block);
        stations.put(origin.offset(x, y, z), station);
    }

    static void label(ServerLevel level, double x, double y, double z, String text) {
        Vec3 at = new Vec3(origin.getX() + x + 0.5, origin.getY() + y, origin.getZ() + z + 0.5);
        Scenes.command(level, "summon minecraft:text_display " + Scenes.at(at) + " {billboard:\"center\",text:'{\"text\":\""
            + text + "\"}',Tags:[\"potato_temp\",\"" + TAG + "\"]}");
    }

    static void build(ServerLevel level) {
        stations.clear();
        for (int x = -W - 1; x <= W + 1; x++) {
            for (int z = -D - 1; z <= D + 1; z++) {
                boolean wall = Math.abs(x) == W + 1 || Math.abs(z) == D + 1;
                set(level, x, 0, z, z == 0 ? Blocks.BLUE_CONCRETE : Blocks.LIGHT_GRAY_CONCRETE);
                for (int y = 1; y <= 4; y++) {
                    boolean window = (y == 2 || y == 3) && Math.floorMod(x + z, 4) < 2;
                    set(level, x, y, z, !wall ? Blocks.AIR : window ? Blocks.GLASS : Blocks.QUARTZ_BLOCK);
                }
                set(level, x, 5, z, !wall && x % 4 == 0 && z % 4 == 0 ? Blocks.SEA_LANTERN : Blocks.SMOOTH_QUARTZ);
            }
        }
        // 20 рабочих мест
        for (int x = -12; x <= 8; x += 5) {
            for (int z : new int[] {-10, -5, 5, 10}) {
                set(level, x, 1, z, Blocks.DARK_OAK_PLANKS);
                station(level, x, 2, z, computer, Station.PC);
                set(level, x, 1, z + 1, Furniture.get("chair"));
                set(level, x + 2, 1, z, Blocks.LIGHT_BLUE_WOOL);
                set(level, x + 2, 2, z, Blocks.LIGHT_BLUE_WOOL);
            }
        }
        // туалет
        for (int z = -D; z <= -7; z++) {
            for (int y = 1; y <= 4; y++) set(level, 13, y, z, z == -11 && y < 3 ? Blocks.AIR : Blocks.QUARTZ_BLOCK);
        }
        for (int x = 14; x <= W; x++) {
            for (int y = 1; y <= 4; y++) set(level, x, y, -7, Blocks.QUARTZ_BLOCK);
        }
        for (int x = 15; x <= 19; x += 2) {
            station(level, x, 1, -14, Furniture.get("toilet"), Station.TOILET);
            set(level, x, 1, -15, Blocks.QUARTZ_BLOCK);
        }
        set(level, 17, 4, -11, Blocks.SEA_LANTERN);
        // кабинет начальника
        for (int z = 7; z <= D; z++) {
            for (int y = 1; y <= 4; y++) set(level, 13, y, z, z == 11 && y < 3 ? Blocks.AIR : Blocks.SPRUCE_PLANKS);
        }
        for (int x = 14; x <= W; x++) {
            for (int y = 1; y <= 4; y++) set(level, x, y, 7, Blocks.SPRUCE_PLANKS);
        }
        set(level, 17, 1, 11, Blocks.DARK_OAK_PLANKS);
        set(level, 17, 4, 11, Blocks.SEA_LANTERN);
        station(level, W, 1, 14, Blocks.REDSTONE_BLOCK, Station.BUTTON);
        // печать и уничтожение
        station(level, 19, 1, -2, Furniture.get("printer"), Station.PRINTER);
        station(level, 19, 1, 2, Furniture.get("shredder"), Station.SHREDDER);
        // кухня и прочее
        set(level, -19, 1, 12, Blocks.SPRUCE_PLANKS);
        station(level, -19, 2, 12, Furniture.get("coffee"), Station.COFFEE_MACHINE);
        station(level, -19, 1, 14, Furniture.get("fridge"), Station.FRIDGE);
        station(level, -19, 1, 10, Furniture.get("microwave"), Station.MICROWAVE);
        set(level, -19, 1, -8, Blocks.QUARTZ_BLOCK);
        station(level, -19, 2, -8, Furniture.get("cooler"), Station.COOLER);
        station(level, -19, 1, -12, Furniture.get("vending"), Station.VENDING);
        station(level, -W - 1, 1, 0, Blocks.IRON_BLOCK, Station.EXIT);
        station(level, -W - 1, 2, 0, Blocks.IRON_BLOCK, Station.EXIT);
        for (int x = -15; x <= 9; x += 8) {
            set(level, x, 1, -D, Blocks.POTTED_CACTUS);
            set(level, x, 1, D, Blocks.POTTED_CACTUS);
        }
    }

    static void populate(ServerLevel level) {
        label(level, -19.5, 3.3, 0, "ВЫХОД (нет)");
        label(level, 19, 2.5, -2, "Принтер");
        label(level, 19, 2.5, 2, "Шредер");
        label(level, 17, 2.6, -13.5, "Унитазы: чистить вилкой");
        label(level, -19, 3.4, 12, "Кофе");
        label(level, -19, 3.4, -8, "Кулер");
        label(level, -19, 2.4, 10, "Микроволновка");
        label(level, -19, 2.4, 14, "Холодильник");
        label(level, -19, 2.4, -12, "Автомат с едой");
        label(level, W, 2.5, 14, "НЕ НАЖИМАТЬ");
        label(level, 13, 3.5, 11, "Начальник");
        label(level, -2, 3.8, -10, "Компьютеры: сдай отчёт");
        for (int i = 0; i < 14; i++) {
            worker(level, -15 + R.nextInt(26), i % 2 == 0 ? -2 : 2, "Клерк", false);
        }
        worker(level, 18, 11, "Начальник", true);
    }

    static void worker(ServerLevel level, int x, int z, String name, boolean boss) {
        Clerk clerk = CLERK.create(level);
        if (clerk == null) return;
        clerk.moveTo(origin.getX() + x + 0.5, origin.getY() + 1, origin.getZ() + z + 0.5, 90, 0);
        clerk.setCustomName(Component.literal(name));
        clerk.addTag(Control.TAG);
        clerk.addTag(TAG);
        clerk.setPersistenceRequired();
        clerk.setInvulnerable(true);
        if (boss) {
            clerk.addTag("potato_boss");
            clerk.setCustomNameVisible(true);
            clerk.setNoAi(true);
        }
        level.addFreshEntity(clerk);
    }

    static void demolish(ServerLevel level) {
        if (origin == null) return;
        List<Entity> found = new ArrayList<>();
        for (Entity e : level.getAllEntities()) {
            boolean intern = e.getType() == EntityType.CHICKEN && e.getTags().contains(Control.TAG)
                && e.getY() > FLOOR - 2;
            if (intern || e.getTags().contains(TAG) && !(e instanceof ServerPlayer)) found.add(e);
        }
        found.forEach(Entity::discard);
        for (int x = -W - 1; x <= W + 1; x++) {
            for (int z = -D - 1; z <= D + 1; z++) {
                for (int y = 5; y >= 0; y--) set(level, x, y, z, Blocks.AIR);
            }
        }
        stations.clear();
        origin = null;
    }
}
EOF

cat > src/main/java/potatosword/Clerk.java << 'EOF'
package potatosword;

import net.minecraft.server.level.ServerPlayer;
import net.minecraft.world.InteractionHand;
import net.minecraft.world.InteractionResult;
import net.minecraft.world.entity.EntityType;
import net.minecraft.world.entity.PathfinderMob;
import net.minecraft.world.entity.ai.goal.LookAtPlayerGoal;
import net.minecraft.world.entity.ai.goal.RandomStrollGoal;
import net.minecraft.world.entity.player.Player;
import net.minecraft.world.level.Level;

public class Clerk extends PathfinderMob {
    public Clerk(EntityType<? extends PathfinderMob> type, Level level) {
        super(type, level);
    }

    @Override
    protected void registerGoals() {
        goalSelector.addGoal(1, new RandomStrollGoal(this, 0.6, 20));
        goalSelector.addGoal(2, new LookAtPlayerGoal(this, Player.class, 6.0f));
    }

    @Override
    protected InteractionResult mobInteract(Player player, InteractionHand hand) {
        if (hand == InteractionHand.MAIN_HAND && player instanceof ServerPlayer p) Office.clerk(p, this);
        return InteractionResult.sidedSuccess(level().isClientSide);
    }
}
EOF

cat > src/main/java/potatosword/ClerkRenderer.java << 'EOF'
package potatosword;

import com.mojang.blaze3d.vertex.PoseStack;
import net.minecraft.client.model.VillagerModel;
import net.minecraft.client.model.geom.ModelLayers;
import net.minecraft.client.renderer.entity.EntityRendererProvider;
import net.minecraft.client.renderer.entity.MobRenderer;
import net.minecraft.resources.ResourceLocation;

public class ClerkRenderer extends MobRenderer<Clerk, VillagerModel<Clerk>> {
    private static final ResourceLocation SKIN = PotatoMod.id("textures/entity/clerk.png");

    public ClerkRenderer(EntityRendererProvider.Context context) {
        super(context, new VillagerModel<>(context.bakeLayer(ModelLayers.VILLAGER)), 0.5f);
    }

    @Override
    protected void scale(Clerk clerk, PoseStack pose, float partial) {
        pose.scale(0.9375f, 0.9375f, 0.9375f);
    }

    @Override
    public ResourceLocation getTextureLocation(Clerk clerk) {
        return SKIN;
    }
}
EOF

cat > src/main/java/potatosword/OfficePc.java << 'EOF'
package potatosword;

import net.fabricmc.fabric.api.client.networking.v1.ClientPlayNetworking;
import net.minecraft.client.gui.GuiGraphics;
import net.minecraft.client.gui.screens.Screen;
import net.minecraft.network.chat.Component;

// рабочий компьютер: жми любые клавиши, отчёт пишется сам
public class OfficePc extends Screen {
    static final String[] LINES = {"КВАРТАЛЬНЫЙ ОТЧЁТ", "1. Картошка выросла на 7%", "2. Кот спал на клавиатуре",
        "3. Принтер снова против нас", "4. Унитаз блестит (вилка)", "5. Нужно больше планёрок",
        "6. Колобок ушёл из компании", "Вывод: всё под контролем"};
    static final int NEEDED = 40;
    private int typed;

    public OfficePc() {
        super(Component.literal("Компьютер"));
    }

    private void type() {
        if (++typed >= NEEDED) {
            ClientPlayNetworking.send(new TokPayload(Control.OFFICE_PC_DONE, 0, 0, 0));
            onClose();
        }
    }

    @Override
    public boolean keyPressed(int key, int scan, int modifiers) {
        if (key == 256) return super.keyPressed(key, scan, modifiers); // Esc
        type();
        return true;
    }

    @Override
    public boolean mouseClicked(double x, double y, int button) {
        type();
        return true;
    }

    @Override
    public void renderBackground(GuiGraphics g, int mouseX, int mouseY, float delta) {
        g.fill(0, 0, width, height, 0xC0000000);
    }

    @Override
    public void render(GuiGraphics g, int mouseX, int mouseY, float delta) {
        super.render(g, mouseX, mouseY, delta);
        int w = 220, h = 150, x = (width - w) / 2, y = (height - h) / 2;
        g.fill(x - 4, y - 4, x + w + 4, y + h + 4, 0xFFB0B0B0);
        g.fill(x, y, x + w, y + h, 0xFF101820);
        g.fill(x, y, x + w, y + 14, 0xFF2050C0);
        g.drawString(font, "ОфисОС - Отчёт.док", x + 5, y + 3, 0xFFFFFF);
        int letters = 0;
        for (String line : LINES) letters += line.length();
        int show = letters * typed / NEEDED;
        for (int i = 0; i < LINES.length && show > 0; i++) {
            g.drawString(font, LINES[i].substring(0, Math.min(show, LINES[i].length())), x + 8, y + 20 + i * 12, 0x55FF55);
            show -= LINES[i].length();
        }
        g.fill(x + 8, y + h - 24, x + w - 8, y + h - 18, 0xFF333333);
        g.fill(x + 8, y + h - 24, x + 8 + (w - 16) * typed / NEEDED, y + h - 18, 0xFF55FF55);
        g.drawCenteredString(font, "Жми любые клавиши или тапай", width / 2, y + h - 12, 0xAAAAAA);
    }

    @Override
    public boolean isPauseScreen() {
        return false;
    }
}
EOF

cat > src/main/resources/assets/potatosword/blockstates/computer.json << 'EOF'
{"variants": {"": {"model": "potatosword:block/computer"}}}
EOF

cat > src/main/resources/assets/potatosword/models/block/computer.json << 'EOF'
{"parent": "minecraft:block/cube_column", "textures": {"end": "potatosword:block/computer_top", "side": "potatosword:block/computer"}}
EOF

cat > src/main/resources/assets/potatosword/models/item/computer.json << 'EOF'
{"parent": "potatosword:block/computer"}
EOF

cat > src/main/resources/assets/potatosword/models/item/fork.json << 'EOF'
{"parent": "minecraft:item/handheld", "textures": {"layer0": "potatosword:item/fork"}}
EOF

base64 -d > src/main/resources/assets/potatosword/textures/block/computer.png << 'EOF'
iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAAVUlEQVR42mM4ceLwf0owA4jQ0NAlC6MYYNN0hySMYYCITQVJGKsB
Uf/xY4IG0MwFRBtA8zBAdg39XEC0ARSlRGy4oqICBePNC1QzICoqiihMlAuIxQBNjGnRE/nkeQAAAABJRU5ErkJggg==
EOF

base64 -d > src/main/resources/assets/potatosword/textures/block/computer_top.png << 'EOF'
iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAAJElEQVR42mM4ceLwf0owwzAyICoqHoyJZVPfgFEvDAsvDF0DACos
Fi6SCZkeAAAAAElFTkSuQmCC
EOF

base64 -d > src/main/resources/assets/potatosword/textures/item/fork.png << 'EOF'
iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAAQklEQVR42mNgoCdoap/2f3BoJsmwfYfP/kfGJLsEXTOIJtkl6K4g
SfO02Uv/k+0NkGYYRnYJWZpJAiNRM7IBDPQGADvDjnIH078vAAAAAElFTkSuQmCC
EOF

base64 -d > src/main/resources/assets/potatosword/textures/entity/clerk.png << 'EOF'
iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAABFElEQVR42u3ZzwnCMBTH8QxRxFMQ8eBFDw7hEE4hntzBJVzEu+N0
g8g7VCpiI03ymjTfBz9oc2ibT/+QpMZ46rizbiiP22Uw9/NpMCb3AgAAAAAAIADAlF6zB/B1IHUmB3jarZsyAJTwCjRN806/XTpQ
/Cvwz0W2bevs9fDRJvvSXgXAr1TzBAAAwPeQdjbjgOoHQhSVptabvQsJAFq1WK5cSLQBoh8XAAAACALwnVBmjN3cX7ZDOwAAAAAA
UDWAHCMk6gCSDiDGHQQgNkB/yXtMtAGiT4Y0AJJ+xAAAoKx1Au2FldGgAAAAAABVAGhPZgAAoLA/OAAAAEDdANkvaACQ+UgLAAAA
AAAAAAAAAAAA8gR4AdthDrB+3SHbAAAAAElFTkSuQmCC
EOF

cp blox-platform-v2.html src/main/resources/blox.html

cat > src/main/java/potatosword/Furniture.java << 'EOF'
package potatosword;

import java.util.*;
import net.minecraft.core.Registry;
import net.minecraft.core.registries.BuiltInRegistries;
import net.minecraft.world.level.block.Block;
import net.minecraft.world.level.block.state.BlockBehaviour;

public class Furniture {
    static final Map<String, Block> BLOCKS = new HashMap<>();

    static void register() {
        for (String n : new String[]{"toilet", "coffee", "printer", "shredder", "microwave", "fridge", "cooler", "vending", "chair"})
            BLOCKS.put(n, Registry.register(BuiltInRegistries.BLOCK, PotatoMod.id(n),
                new Block(BlockBehaviour.Properties.of().strength(-1.0f, 3600000.0f).noOcclusion())));
    }

    static Block get(String n) {
        return BLOCKS.get(n);
    }
}
EOF
mkdir -p src/main/resources/assets/potatosword/blockstates src/main/resources/assets/potatosword/models/block
cat > src/main/resources/assets/potatosword/models/block/computer.json << 'EOF'
{"parent": "minecraft:block/block", "textures": {"g": "minecraft:block/gray_concrete", "l": "minecraft:block/light_gray_concrete", "b": "minecraft:block/light_blue_concrete", "k": "minecraft:block/black_concrete", "particle": "minecraft:block/light_blue_concrete"}, "elements": [{"from": [5, 0, 4], "to": [11, 1, 9], "faces": {"north": {"texture": "#g"}, "south": {"texture": "#g"}, "east": {"texture": "#g"}, "west": {"texture": "#g"}, "up": {"texture": "#g"}, "down": {"texture": "#g"}}}, {"from": [7, 1, 5], "to": [9, 5, 7], "faces": {"north": {"texture": "#g"}, "south": {"texture": "#g"}, "east": {"texture": "#g"}, "west": {"texture": "#g"}, "up": {"texture": "#g"}, "down": {"texture": "#g"}}}, {"from": [1, 4, 5], "to": [15, 14, 7], "faces": {"north": {"texture": "#k"}, "south": {"texture": "#k"}, "east": {"texture": "#k"}, "west": {"texture": "#k"}, "up": {"texture": "#k"}, "down": {"texture": "#k"}}}, {"from": [2, 5, 7], "to": [14, 13, 7.3], "faces": {"north": {"texture": "#b"}, "south": {"texture": "#b"}, "east": {"texture": "#b"}, "west": {"texture": "#b"}, "up": {"texture": "#b"}, "down": {"texture": "#b"}}}, {"from": [3, 0, 11], "to": [13, 1, 15], "faces": {"north": {"texture": "#l"}, "south": {"texture": "#l"}, "east": {"texture": "#l"}, "west": {"texture": "#l"}, "up": {"texture": "#l"}, "down": {"texture": "#l"}}}, {"from": [14, 0, 11], "to": [15.5, 1, 14], "faces": {"north": {"texture": "#g"}, "south": {"texture": "#g"}, "east": {"texture": "#g"}, "west": {"texture": "#g"}, "up": {"texture": "#g"}, "down": {"texture": "#g"}}}]}
EOF
cat > src/main/resources/assets/potatosword/blockstates/computer.json << 'EOF'
{"variants": {"": {"model": "potatosword:block/computer"}}}
EOF
cat > src/main/resources/assets/potatosword/models/block/toilet.json << 'EOF'
{"parent": "minecraft:block/block", "textures": {"i": "minecraft:block/iron_block", "b": "minecraft:block/light_blue_concrete", "w": "minecraft:block/white_concrete", "particle": "minecraft:block/light_blue_concrete"}, "elements": [{"from": [5, 0, 5], "to": [11, 4, 11], "faces": {"north": {"texture": "#w"}, "south": {"texture": "#w"}, "east": {"texture": "#w"}, "west": {"texture": "#w"}, "up": {"texture": "#w"}, "down": {"texture": "#w"}}}, {"from": [3, 4, 4], "to": [13, 8, 14], "faces": {"north": {"texture": "#w"}, "south": {"texture": "#w"}, "east": {"texture": "#w"}, "west": {"texture": "#w"}, "up": {"texture": "#w"}, "down": {"texture": "#w"}}}, {"from": [4, 8, 5], "to": [12, 8.3, 13], "faces": {"north": {"texture": "#b"}, "south": {"texture": "#b"}, "east": {"texture": "#b"}, "west": {"texture": "#b"}, "up": {"texture": "#b"}, "down": {"texture": "#b"}}}, {"from": [3, 8, 4], "to": [13, 9, 5], "faces": {"north": {"texture": "#w"}, "south": {"texture": "#w"}, "east": {"texture": "#w"}, "west": {"texture": "#w"}, "up": {"texture": "#w"}, "down": {"texture": "#w"}}}, {"from": [3, 8, 13], "to": [13, 9, 14], "faces": {"north": {"texture": "#w"}, "south": {"texture": "#w"}, "east": {"texture": "#w"}, "west": {"texture": "#w"}, "up": {"texture": "#w"}, "down": {"texture": "#w"}}}, {"from": [3, 8, 5], "to": [4, 9, 13], "faces": {"north": {"texture": "#w"}, "south": {"texture": "#w"}, "east": {"texture": "#w"}, "west": {"texture": "#w"}, "up": {"texture": "#w"}, "down": {"texture": "#w"}}}, {"from": [12, 8, 5], "to": [13, 9, 13], "faces": {"north": {"texture": "#w"}, "south": {"texture": "#w"}, "east": {"texture": "#w"}, "west": {"texture": "#w"}, "up": {"texture": "#w"}, "down": {"texture": "#w"}}}, {"from": [3, 8, 0], "to": [13, 18, 4], "faces": {"north": {"texture": "#w"}, "south": {"texture": "#w"}, "east": {"texture": "#w"}, "west": {"texture": "#w"}, "up": {"texture": "#w"}, "down": {"texture": "#w"}}}, {"from": [10, 18, 1], "to": [12, 19, 3], "faces": {"north": {"texture": "#i"}, "south": {"texture": "#i"}, "east": {"texture": "#i"}, "west": {"texture": "#i"}, "up": {"texture": "#i"}, "down": {"texture": "#i"}}}]}
EOF
cat > src/main/resources/assets/potatosword/blockstates/toilet.json << 'EOF'
{"variants": {"": {"model": "potatosword:block/toilet"}}}
EOF
cat > src/main/resources/assets/potatosword/models/block/coffee.json << 'EOF'
{"parent": "minecraft:block/block", "textures": {"y": "minecraft:block/yellow_concrete", "g": "minecraft:block/gray_concrete", "k": "minecraft:block/black_concrete", "r": "minecraft:block/red_concrete", "w": "minecraft:block/white_concrete", "n": "minecraft:block/brown_concrete", "i": "minecraft:block/iron_block", "particle": "minecraft:block/gray_concrete"}, "elements": [{"from": [2, 0, 2], "to": [14, 2, 14], "faces": {"north": {"texture": "#g"}, "south": {"texture": "#g"}, "east": {"texture": "#g"}, "west": {"texture": "#g"}, "up": {"texture": "#g"}, "down": {"texture": "#g"}}}, {"from": [2, 2, 2], "to": [14, 14, 7], "faces": {"north": {"texture": "#r"}, "south": {"texture": "#r"}, "east": {"texture": "#r"}, "west": {"texture": "#r"}, "up": {"texture": "#r"}, "down": {"texture": "#r"}}}, {"from": [2, 10, 7], "to": [14, 14, 13], "faces": {"north": {"texture": "#r"}, "south": {"texture": "#r"}, "east": {"texture": "#r"}, "west": {"texture": "#r"}, "up": {"texture": "#r"}, "down": {"texture": "#r"}}}, {"from": [7, 8, 9], "to": [9, 10, 11], "faces": {"north": {"texture": "#i"}, "south": {"texture": "#i"}, "east": {"texture": "#i"}, "west": {"texture": "#i"}, "up": {"texture": "#i"}, "down": {"texture": "#i"}}}, {"from": [6, 2, 9], "to": [10, 6, 13], "faces": {"north": {"texture": "#w"}, "south": {"texture": "#w"}, "east": {"texture": "#w"}, "west": {"texture": "#w"}, "up": {"texture": "#w"}, "down": {"texture": "#w"}}}, {"from": [6.5, 6, 9.5], "to": [9.5, 6.3, 12.5], "faces": {"north": {"texture": "#n"}, "south": {"texture": "#n"}, "east": {"texture": "#n"}, "west": {"texture": "#n"}, "up": {"texture": "#n"}, "down": {"texture": "#n"}}}, {"from": [4, 11, 13], "to": [6, 13, 13.3], "faces": {"north": {"texture": "#y"}, "south": {"texture": "#y"}, "east": {"texture": "#y"}, "west": {"texture": "#y"}, "up": {"texture": "#y"}, "down": {"texture": "#y"}}}, {"from": [10, 11, 13], "to": [12, 13, 13.3], "faces": {"north": {"texture": "#w"}, "south": {"texture": "#w"}, "east": {"texture": "#w"}, "west": {"texture": "#w"}, "up": {"texture": "#w"}, "down": {"texture": "#w"}}}, {"from": [3, 14, 3], "to": [13, 16, 8], "faces": {"north": {"texture": "#k"}, "south": {"texture": "#k"}, "east": {"texture": "#k"}, "west": {"texture": "#k"}, "up": {"texture": "#k"}, "down": {"texture": "#k"}}}]}
EOF
cat > src/main/resources/assets/potatosword/blockstates/coffee.json << 'EOF'
{"variants": {"": {"model": "potatosword:block/coffee", "y": 270}}}
EOF
cat > src/main/resources/assets/potatosword/models/block/printer.json << 'EOF'
{"parent": "minecraft:block/block", "textures": {"g": "minecraft:block/gray_concrete", "l": "minecraft:block/light_gray_concrete", "b": "minecraft:block/light_blue_concrete", "w": "minecraft:block/white_concrete", "particle": "minecraft:block/light_blue_concrete"}, "elements": [{"from": [1, 0, 2], "to": [15, 7, 14], "faces": {"north": {"texture": "#l"}, "south": {"texture": "#l"}, "east": {"texture": "#l"}, "west": {"texture": "#l"}, "up": {"texture": "#l"}, "down": {"texture": "#l"}}}, {"from": [2, 7, 3], "to": [14, 10, 11], "faces": {"north": {"texture": "#g"}, "south": {"texture": "#g"}, "east": {"texture": "#g"}, "west": {"texture": "#g"}, "up": {"texture": "#g"}, "down": {"texture": "#g"}}}, {"from": [4, 10, 2], "to": [12, 16, 3], "faces": {"north": {"texture": "#w"}, "south": {"texture": "#w"}, "east": {"texture": "#w"}, "west": {"texture": "#w"}, "up": {"texture": "#w"}, "down": {"texture": "#w"}}}, {"from": [4, 2, 14], "to": [12, 3, 16], "faces": {"north": {"texture": "#w"}, "south": {"texture": "#w"}, "east": {"texture": "#w"}, "west": {"texture": "#w"}, "up": {"texture": "#w"}, "down": {"texture": "#w"}}}, {"from": [11, 8, 11], "to": [13, 9, 13], "faces": {"north": {"texture": "#b"}, "south": {"texture": "#b"}, "east": {"texture": "#b"}, "west": {"texture": "#b"}, "up": {"texture": "#b"}, "down": {"texture": "#b"}}}]}
EOF
cat > src/main/resources/assets/potatosword/blockstates/printer.json << 'EOF'
{"variants": {"": {"model": "potatosword:block/printer", "y": 90}}}
EOF
cat > src/main/resources/assets/potatosword/models/block/shredder.json << 'EOF'
{"parent": "minecraft:block/block", "textures": {"g": "minecraft:block/gray_concrete", "k": "minecraft:block/black_concrete", "r": "minecraft:block/red_concrete", "w": "minecraft:block/white_concrete", "l": "minecraft:block/light_gray_concrete", "particle": "minecraft:block/gray_concrete"}, "elements": [{"from": [3, 0, 4], "to": [13, 11, 12], "faces": {"north": {"texture": "#g"}, "south": {"texture": "#g"}, "east": {"texture": "#g"}, "west": {"texture": "#g"}, "up": {"texture": "#g"}, "down": {"texture": "#g"}}}, {"from": [2, 11, 3], "to": [14, 14, 13], "faces": {"north": {"texture": "#k"}, "south": {"texture": "#k"}, "east": {"texture": "#k"}, "west": {"texture": "#k"}, "up": {"texture": "#k"}, "down": {"texture": "#k"}}}, {"from": [4, 14, 7], "to": [12, 14.3, 9], "faces": {"north": {"texture": "#l"}, "south": {"texture": "#l"}, "east": {"texture": "#l"}, "west": {"texture": "#l"}, "up": {"texture": "#l"}, "down": {"texture": "#l"}}}, {"from": [5, 14, 7.5], "to": [11, 19, 8.5], "faces": {"north": {"texture": "#w"}, "south": {"texture": "#w"}, "east": {"texture": "#w"}, "west": {"texture": "#w"}, "up": {"texture": "#w"}, "down": {"texture": "#w"}}}, {"from": [11, 12, 13], "to": [13, 13, 13.3], "faces": {"north": {"texture": "#r"}, "south": {"texture": "#r"}, "east": {"texture": "#r"}, "west": {"texture": "#r"}, "up": {"texture": "#r"}, "down": {"texture": "#r"}}}]}
EOF
cat > src/main/resources/assets/potatosword/blockstates/shredder.json << 'EOF'
{"variants": {"": {"model": "potatosword:block/shredder", "y": 90}}}
EOF
cat > src/main/resources/assets/potatosword/models/block/microwave.json << 'EOF'
{"parent": "minecraft:block/block", "textures": {"g": "minecraft:block/gray_concrete", "k": "minecraft:block/black_concrete", "b": "minecraft:block/light_blue_concrete", "l": "minecraft:block/light_gray_concrete", "i": "minecraft:block/iron_block", "particle": "minecraft:block/light_blue_concrete"}, "elements": [{"from": [0, 0, 3], "to": [16, 10, 13], "faces": {"north": {"texture": "#i"}, "south": {"texture": "#i"}, "east": {"texture": "#i"}, "west": {"texture": "#i"}, "up": {"texture": "#i"}, "down": {"texture": "#i"}}}, {"from": [1, 1, 13], "to": [11, 9, 13.3], "faces": {"north": {"texture": "#k"}, "south": {"texture": "#k"}, "east": {"texture": "#k"}, "west": {"texture": "#k"}, "up": {"texture": "#k"}, "down": {"texture": "#k"}}}, {"from": [12, 7, 13], "to": [15, 9, 13.3], "faces": {"north": {"texture": "#b"}, "south": {"texture": "#b"}, "east": {"texture": "#b"}, "west": {"texture": "#b"}, "up": {"texture": "#b"}, "down": {"texture": "#b"}}}, {"from": [12, 2, 13], "to": [15, 5, 13.3], "faces": {"north": {"texture": "#g"}, "south": {"texture": "#g"}, "east": {"texture": "#g"}, "west": {"texture": "#g"}, "up": {"texture": "#g"}, "down": {"texture": "#g"}}}, {"from": [10, 2, 13], "to": [11, 8, 14], "faces": {"north": {"texture": "#l"}, "south": {"texture": "#l"}, "east": {"texture": "#l"}, "west": {"texture": "#l"}, "up": {"texture": "#l"}, "down": {"texture": "#l"}}}]}
EOF
cat > src/main/resources/assets/potatosword/blockstates/microwave.json << 'EOF'
{"variants": {"": {"model": "potatosword:block/microwave", "y": 270}}}
EOF
cat > src/main/resources/assets/potatosword/models/block/fridge.json << 'EOF'
{"parent": "minecraft:block/block", "textures": {"y": "minecraft:block/yellow_concrete", "g": "minecraft:block/gray_concrete", "i": "minecraft:block/iron_block", "w": "minecraft:block/white_concrete", "particle": "minecraft:block/gray_concrete"}, "elements": [{"from": [1, 0, 1], "to": [15, 30, 13], "faces": {"north": {"texture": "#w"}, "south": {"texture": "#w"}, "east": {"texture": "#w"}, "west": {"texture": "#w"}, "up": {"texture": "#w"}, "down": {"texture": "#w"}}}, {"from": [1, 0, 13], "to": [15, 19, 14], "faces": {"north": {"texture": "#i"}, "south": {"texture": "#i"}, "east": {"texture": "#i"}, "west": {"texture": "#i"}, "up": {"texture": "#i"}, "down": {"texture": "#i"}}}, {"from": [1, 20, 13], "to": [15, 30, 14], "faces": {"north": {"texture": "#i"}, "south": {"texture": "#i"}, "east": {"texture": "#i"}, "west": {"texture": "#i"}, "up": {"texture": "#i"}, "down": {"texture": "#i"}}}, {"from": [12, 10, 14], "to": [13, 17, 15], "faces": {"north": {"texture": "#g"}, "south": {"texture": "#g"}, "east": {"texture": "#g"}, "west": {"texture": "#g"}, "up": {"texture": "#g"}, "down": {"texture": "#g"}}}, {"from": [12, 22, 14], "to": [13, 27, 15], "faces": {"north": {"texture": "#g"}, "south": {"texture": "#g"}, "east": {"texture": "#g"}, "west": {"texture": "#g"}, "up": {"texture": "#g"}, "down": {"texture": "#g"}}}, {"from": [4, 24, 14], "to": [7, 27, 14.3], "faces": {"north": {"texture": "#y"}, "south": {"texture": "#y"}, "east": {"texture": "#y"}, "west": {"texture": "#y"}, "up": {"texture": "#y"}, "down": {"texture": "#y"}}}]}
EOF
cat > src/main/resources/assets/potatosword/blockstates/fridge.json << 'EOF'
{"variants": {"": {"model": "potatosword:block/fridge", "y": 270}}}
EOF
cat > src/main/resources/assets/potatosword/models/block/cooler.json << 'EOF'
{"parent": "minecraft:block/block", "textures": {"l": "minecraft:block/light_gray_concrete", "r": "minecraft:block/red_concrete", "b": "minecraft:block/light_blue_concrete", "w": "minecraft:block/white_concrete", "particle": "minecraft:block/light_blue_concrete"}, "elements": [{"from": [3, 0, 3], "to": [13, 9, 13], "faces": {"north": {"texture": "#w"}, "south": {"texture": "#w"}, "east": {"texture": "#w"}, "west": {"texture": "#w"}, "up": {"texture": "#w"}, "down": {"texture": "#w"}}}, {"from": [5, 6, 13], "to": [7, 8, 14], "faces": {"north": {"texture": "#b"}, "south": {"texture": "#b"}, "east": {"texture": "#b"}, "west": {"texture": "#b"}, "up": {"texture": "#b"}, "down": {"texture": "#b"}}}, {"from": [9, 6, 13], "to": [11, 8, 14], "faces": {"north": {"texture": "#r"}, "south": {"texture": "#r"}, "east": {"texture": "#r"}, "west": {"texture": "#r"}, "up": {"texture": "#r"}, "down": {"texture": "#r"}}}, {"from": [6, 9, 6], "to": [10, 11, 10], "faces": {"north": {"texture": "#l"}, "south": {"texture": "#l"}, "east": {"texture": "#l"}, "west": {"texture": "#l"}, "up": {"texture": "#l"}, "down": {"texture": "#l"}}}, {"from": [4, 11, 4], "to": [12, 21, 12], "faces": {"north": {"texture": "#b"}, "south": {"texture": "#b"}, "east": {"texture": "#b"}, "west": {"texture": "#b"}, "up": {"texture": "#b"}, "down": {"texture": "#b"}}}]}
EOF
cat > src/main/resources/assets/potatosword/blockstates/cooler.json << 'EOF'
{"variants": {"": {"model": "potatosword:block/cooler", "y": 270}}}
EOF
cat > src/main/resources/assets/potatosword/models/block/vending.json << 'EOF'
{"parent": "minecraft:block/block", "textures": {"y": "minecraft:block/yellow_concrete", "g": "minecraft:block/gray_concrete", "k": "minecraft:block/black_concrete", "r": "minecraft:block/red_concrete", "w": "minecraft:block/white_concrete", "l": "minecraft:block/light_gray_concrete", "c": "minecraft:block/cyan_concrete", "particle": "minecraft:block/cyan_concrete"}, "elements": [{"from": [0, 0, 2], "to": [16, 30, 13], "faces": {"north": {"texture": "#r"}, "south": {"texture": "#r"}, "east": {"texture": "#r"}, "west": {"texture": "#r"}, "up": {"texture": "#r"}, "down": {"texture": "#r"}}}, {"from": [1, 8, 13], "to": [11, 27, 13.3], "faces": {"north": {"texture": "#k"}, "south": {"texture": "#k"}, "east": {"texture": "#k"}, "west": {"texture": "#k"}, "up": {"texture": "#k"}, "down": {"texture": "#k"}}}, {"from": [2, 10, 13.3], "to": [4, 14, 13.8], "faces": {"north": {"texture": "#y"}, "south": {"texture": "#y"}, "east": {"texture": "#y"}, "west": {"texture": "#y"}, "up": {"texture": "#y"}, "down": {"texture": "#y"}}}, {"from": [5, 10, 13.3], "to": [7, 14, 13.8], "faces": {"north": {"texture": "#c"}, "south": {"texture": "#c"}, "east": {"texture": "#c"}, "west": {"texture": "#c"}, "up": {"texture": "#c"}, "down": {"texture": "#c"}}}, {"from": [8, 10, 13.3], "to": [10, 14, 13.8], "faces": {"north": {"texture": "#w"}, "south": {"texture": "#w"}, "east": {"texture": "#w"}, "west": {"texture": "#w"}, "up": {"texture": "#w"}, "down": {"texture": "#w"}}}, {"from": [2, 16, 13.3], "to": [4, 20, 13.8], "faces": {"north": {"texture": "#y"}, "south": {"texture": "#y"}, "east": {"texture": "#y"}, "west": {"texture": "#y"}, "up": {"texture": "#y"}, "down": {"texture": "#y"}}}, {"from": [5, 16, 13.3], "to": [7, 20, 13.8], "faces": {"north": {"texture": "#c"}, "south": {"texture": "#c"}, "east": {"texture": "#c"}, "west": {"texture": "#c"}, "up": {"texture": "#c"}, "down": {"texture": "#c"}}}, {"from": [8, 16, 13.3], "to": [10, 20, 13.8], "faces": {"north": {"texture": "#w"}, "south": {"texture": "#w"}, "east": {"texture": "#w"}, "west": {"texture": "#w"}, "up": {"texture": "#w"}, "down": {"texture": "#w"}}}, {"from": [2, 22, 13.3], "to": [4, 26, 13.8], "faces": {"north": {"texture": "#y"}, "south": {"texture": "#y"}, "east": {"texture": "#y"}, "west": {"texture": "#y"}, "up": {"texture": "#y"}, "down": {"texture": "#y"}}}, {"from": [5, 22, 13.3], "to": [7, 26, 13.8], "faces": {"north": {"texture": "#c"}, "south": {"texture": "#c"}, "east": {"texture": "#c"}, "west": {"texture": "#c"}, "up": {"texture": "#c"}, "down": {"texture": "#c"}}}, {"from": [8, 22, 13.3], "to": [10, 26, 13.8], "faces": {"north": {"texture": "#w"}, "south": {"texture": "#w"}, "east": {"texture": "#w"}, "west": {"texture": "#w"}, "up": {"texture": "#w"}, "down": {"texture": "#w"}}}, {"from": [12, 14, 13], "to": [15, 24, 13.3], "faces": {"north": {"texture": "#l"}, "south": {"texture": "#l"}, "east": {"texture": "#l"}, "west": {"texture": "#l"}, "up": {"texture": "#l"}, "down": {"texture": "#l"}}}, {"from": [2, 2, 13], "to": [11, 6, 13.5], "faces": {"north": {"texture": "#g"}, "south": {"texture": "#g"}, "east": {"texture": "#g"}, "west": {"texture": "#g"}, "up": {"texture": "#g"}, "down": {"texture": "#g"}}}]}
EOF
cat > src/main/resources/assets/potatosword/blockstates/vending.json << 'EOF'
{"variants": {"": {"model": "potatosword:block/vending", "y": 270}}}
EOF
cat > src/main/resources/assets/potatosword/models/block/chair.json << 'EOF'
{"parent": "minecraft:block/block", "textures": {"g": "minecraft:block/gray_concrete", "c": "minecraft:block/cyan_concrete", "particle": "minecraft:block/cyan_concrete"}, "elements": [{"from": [7, 1, 7], "to": [9, 8, 9], "faces": {"north": {"texture": "#g"}, "south": {"texture": "#g"}, "east": {"texture": "#g"}, "west": {"texture": "#g"}, "up": {"texture": "#g"}, "down": {"texture": "#g"}}}, {"from": [3, 0, 7], "to": [13, 1, 9], "faces": {"north": {"texture": "#g"}, "south": {"texture": "#g"}, "east": {"texture": "#g"}, "west": {"texture": "#g"}, "up": {"texture": "#g"}, "down": {"texture": "#g"}}}, {"from": [7, 0, 3], "to": [9, 1, 13], "faces": {"north": {"texture": "#g"}, "south": {"texture": "#g"}, "east": {"texture": "#g"}, "west": {"texture": "#g"}, "up": {"texture": "#g"}, "down": {"texture": "#g"}}}, {"from": [3, 8, 3], "to": [13, 10, 13], "faces": {"north": {"texture": "#c"}, "south": {"texture": "#c"}, "east": {"texture": "#c"}, "west": {"texture": "#c"}, "up": {"texture": "#c"}, "down": {"texture": "#c"}}}, {"from": [3, 10, 3], "to": [13, 20, 5], "faces": {"north": {"texture": "#c"}, "south": {"texture": "#c"}, "east": {"texture": "#c"}, "west": {"texture": "#c"}, "up": {"texture": "#c"}, "down": {"texture": "#c"}}}]}
EOF
cat > src/main/resources/assets/potatosword/blockstates/chair.json << 'EOF'
{"variants": {"": {"model": "potatosword:block/chair", "y": 180}}}
EOF
