package com.shengyu.module.system.service.im;

import lombok.AllArgsConstructor;
import lombok.Getter;

import java.io.UnsupportedEncodingException;
import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;
import java.util.Arrays;
import java.util.List;

/**
 * Gitee 开源斗图表情包初始化资源目录（来自 gitee.com/Vinko0/ChineseBQB，共 50 个精选表情）
 *
 * @author 圣钰科技
 */
public final class ImMemeGiteeCatalog {

    private static final String GITEE_RAW_PREFIX = "https://gitee.com/Vinko0/ChineseBQB/raw/master/";

    private ImMemeGiteeCatalog() {
    }

    @Getter
    @AllArgsConstructor
    public static class MemeSeedItem {
        private final String title;
        private final String tags;
        private final String repoPath;
        private final int sortNo;

        public String buildEncodedRawUrl() {
            String[] segments = repoPath.split("/");
            StringBuilder sb = new StringBuilder(GITEE_RAW_PREFIX);
            for (int i = 0; i < segments.length; i++) {
                if (i > 0) {
                    sb.append('/');
                }
                try {
                    sb.append(URLEncoder.encode(segments[i], StandardCharsets.UTF_8.name()).replace("+", "%20"));
                } catch (UnsupportedEncodingException e) {
                    throw new IllegalStateException(e);
                }
            }
            return sb.toString();
        }

        public String extractFileName() {
            int idx = repoPath.lastIndexOf('/');
            return idx >= 0 ? repoPath.substring(idx + 1) : repoPath;
        }
    }

    public static List<MemeSeedItem> getSeeds() {
        return Arrays.asList(
                new MemeSeedItem("早安", "早安,早上好,问候,熊猫头,zaoan", "015Golden_Curator_Panda金馆长熊猫🐼BQB/熊猫头_早.jpg", 200),
                new MemeSeedItem("我错了下次还敢", "认错,我错了,下次还敢,熊猫头,cuole", "015Golden_Curator_Panda金馆长熊猫🐼BQB/熊猫头_我错了_下次还敢.jpg", 198),
                new MemeSeedItem("不过如此", "不过如此,淡定,装逼,熊猫头,buguoruci", "015Golden_Curator_Panda金馆长熊猫🐼BQB/熊猫头_不过如此.jpg", 196),
                new MemeSeedItem("伸头问号", "问号,疑惑,什么鬼,熊猫头,wenhao", "015Golden_Curator_Panda金馆长熊猫🐼BQB/熊猫头_伸头问号.jpg", 194),
                new MemeSeedItem("哭泣委屈", "哭泣,委屈,难受,想哭,熊猫头,ku", "015Golden_Curator_Panda金馆长熊猫🐼BQB/熊猫头_哭泣.jpg", 192),
                new MemeSeedItem("太社会了", "社会,厉害,大佬,牛逼,熊猫头,shehui", "015Golden_Curator_Panda金馆长熊猫🐼BQB/熊猫头_太社会了.jpg", 190),
                new MemeSeedItem("无语了", "无语,尴尬,翻白眼,熊猫头,wuyu", "015Golden_Curator_Panda金馆长熊猫🐼BQB/熊猫头_无语.jpg", 188),
                new MemeSeedItem("疯狂暗示", "暗示,懂的都懂,眼神,熊猫头,anshi", "015Golden_Curator_Panda金馆长熊猫🐼BQB/熊猫头_疯狂暗示.jpg", 186),
                new MemeSeedItem("盘他", "盘他,搞他,冲,熊猫头,panta", "015Golden_Curator_Panda金馆长熊猫🐼BQB/熊猫头_盘他.jpg", 184),
                new MemeSeedItem("缓缓喝茶", "喝茶,吃瓜,淡定,摸鱼,熊猫头,hecha", "015Golden_Curator_Panda金馆长熊猫🐼BQB/熊猫头_缓缓地喝着龙井.jpg", 182),
                new MemeSeedItem("聊天结束", "拜拜,结束,散会,再见,熊猫头,jieshu", "015Golden_Curator_Panda金馆长熊猫🐼BQB/熊猫头_聊天结束.jpg", 180),
                new MemeSeedItem("震惊了", "震惊,惊讶,离谱,熊猫头,zhenjing", "015Golden_Curator_Panda金馆长熊猫🐼BQB/熊猫头_震惊.jpg", 178),
                new MemeSeedItem("一脸诧异", "诧异,惊讶,真的假的,熊猫头,chayi", "015Golden_Curator_Panda金馆长熊猫🐼BQB/熊猫头_诧异.jpg", 176),
                new MemeSeedItem("那我加一", "加一,+1,跟风,附议,熊猫头,jiayi", "015Golden_Curator_Panda金馆长熊猫🐼BQB/熊猫头_那我加一.gif", 174),
                new MemeSeedItem("摸耳朵尴尬", "尴尬,摸耳朵,害羞,熊猫头,ganga", "015Golden_Curator_Panda金馆长熊猫🐼BQB/熊猫头_摸耳朵.gif", 172),
                new MemeSeedItem("行都依你", "妥妥的,依你,好的,收到,熊猫头,yini", "015Golden_Curator_Panda金馆长熊猫🐼BQB/熊猫头_行_爸都依你.gif", 170),
                new MemeSeedItem("点名批评", "批评,点名,严肃,熊猫头,piping", "015Golden_Curator_Panda金馆长熊猫🐼BQB/熊猫头_点名批评.jpg", 168),
                new MemeSeedItem("懒惰成性", "懒惰,躺平,摸鱼,不想动,熊猫头,tangping", "015Golden_Curator_Panda金馆长熊猫🐼BQB/熊猫头_懒惰成性.jpg", 166),
                new MemeSeedItem("我就是群主", "群主,篡位,搞笑,熊猫头,qunzhu", "015Golden_Curator_Panda金馆长熊猫🐼BQB/熊猫头_群主不在我就是群主.jpg", 164),
                new MemeSeedItem("你再说一次", "生气,威胁,再说一遍,熊猫头,shengqi", "015Golden_Curator_Panda金馆长熊猫🐼BQB/熊猫头_你再说一次.gif", 162),
                new MemeSeedItem("有本事来打我", "挑衅,打我呀,嚣张,熊猫头,dawo", "015Golden_Curator_Panda金馆长熊猫🐼BQB/熊猫头_有本事你来打我.jpg", 160),
                new MemeSeedItem("帅气姿势", "姿势,帅气,得意,熊猫头,zishi", "015Golden_Curator_Panda金馆长熊猫🐼BQB/熊猫头_姿势.jpg", 158),
                new MemeSeedItem("今天太阳真小", "天气,太阳,闲聊,熊猫头,taiyang", "015Golden_Curator_Panda金馆长熊猫🐼BQB/熊猫头_今天太阳那叫一个小啊.jpg", 156),
                new MemeSeedItem("家庭条件有限", "穷,没钱,家庭条件,熊猫头,qiong", "015Golden_Curator_Panda金馆长熊猫🐼BQB/熊猫头_因为我的家庭条件你也知道.jpg", 154),
                new MemeSeedItem("收点房租", "房租,幽默,套路,熊猫头,fangzu", "015Golden_Curator_Panda金馆长熊猫🐼BQB/熊猫头_想和你住_然后收点房租.jpg", 152),
                new MemeSeedItem("你气任你气", "打游戏,直男,淡定,熊猫头,youxi", "015Golden_Curator_Panda金馆长熊猫🐼BQB/熊猫头_直男_你气任你气我打我游戏.jpg", 150),
                new MemeSeedItem("喝水啊", "喝水,多喝热水,直男,熊猫头,heshui", "015Golden_Curator_Panda金馆长熊猫🐼BQB/熊猫头_直男_又咋了_喝水啊.jpg", 148),
                new MemeSeedItem("怎么又生气", "生气,哄人,直男,熊猫头,shengqi", "015Golden_Curator_Panda金馆长熊猫🐼BQB/熊猫头_直男_怎么又生气.jpg", 146),
                new MemeSeedItem("不想和你吵", "吵架,冷静,不想吵,熊猫头,chaojia", "015Golden_Curator_Panda金馆长熊猫🐼BQB/熊猫头_直男_我不想和你吵.png", 144),
                new MemeSeedItem("我哪里做错了", "委屈,做错了,疑惑,熊猫头,cuole", "015Golden_Curator_Panda金馆长熊猫🐼BQB/熊猫头_直男_我哪里做错了.jpg", 142),
                new MemeSeedItem("多给点分吧", "求放过,考试,加分,熊猫头,jiafen", "015Golden_Curator_Panda金馆长熊猫🐼BQB/熊猫头_老师，多给点分吧.jpg", 140),
                new MemeSeedItem("基础如此扎实", "程序员,代码,技术,大佬,熊猫头,js", "015Golden_Curator_Panda金馆长熊猫🐼BQB/熊猫头_这该死的群友_JavaScript基础竟如此扎实.jpg", 138),
                new MemeSeedItem("大佬基础太扎实", "大佬,学霸,考研,内卷,熊猫头,neijuan", "015Golden_Curator_Panda金馆长熊猫🐼BQB/熊猫头_国家线猛涨_都是你们这群基础扎实的大佬造成的.jpg", 136),
                new MemeSeedItem("你有什么问题", "问题,疑惑,英文,熊猫头,problem", "015Golden_Curator_Panda金馆长熊猫🐼BQB/熊猫头_whats_your_problem.jpg", 134),
                new MemeSeedItem("经典熊猫笑", "微笑,开心,熊猫头,xiao", "015Golden_Curator_Panda金馆长熊猫🐼BQB/熊猫脸1.jpg", 132),
                new MemeSeedItem("熊猫头凝视", "凝视,盯着你,暗中观察,熊猫头,ningshi", "015Golden_Curator_Panda金馆长熊猫🐼BQB/熊猫脸2.jpg", 130),
                new MemeSeedItem("熊猫头狂笑", "哈哈,大笑,狂笑,熊猫头,haha", "015Golden_Curator_Panda金馆长熊猫🐼BQB/熊猫脸3.gif", 128),
                new MemeSeedItem("摸鱼快乐", "摸鱼,开心,摇摆,动图,moyu", "015Golden_Curator_Panda金馆长熊猫🐼BQB/表情宅提供00001.gif", 126),
                new MemeSeedItem("收到收到", "收到,OK,好的,点头,动图,shoudao", "015Golden_Curator_Panda金馆长熊猫🐼BQB/表情宅提供00002.gif", 124),
                new MemeSeedItem("加油打气", "加油,冲鸭,奥利给,动图,jiayou", "015Golden_Curator_Panda金馆长熊猫🐼BQB/表情宅提供00003.gif", 122),
                new MemeSeedItem("鹦鹉兄弟震惊", "鹦鹉兄弟,震惊,呆滞,动图,yingwu", "012Parrot_鹦鹉🐦BQB/鹦鹉兄弟1.gif", 120),
                new MemeSeedItem("鹦鹉兄弟鼓掌", "鹦鹉兄弟,鼓掌,赞,厉害,动图,guzhang", "012Parrot_鹦鹉🐦BQB/鹦鹉兄弟10.gif", 118),
                new MemeSeedItem("鹦鹉兄弟开心", "鹦鹉兄弟,开心,跳舞,快乐,动图,kaixin", "012Parrot_鹦鹉🐦BQB/鹦鹉兄弟11.gif", 116),
                new MemeSeedItem("鹦鹉兄弟围观", "鹦鹉兄弟,围观,吃瓜,动图,weiguan", "012Parrot_鹦鹉🐦BQB/鹦鹉兄弟12.gif", 114),
                new MemeSeedItem("小猪佩奇开心", "小猪佩奇,开心,可爱,动图,peiqi", "013PigPecs_小猪佩奇👑BQB/小猪佩奇1.gif", 112),
                new MemeSeedItem("小猪佩奇冲呀", "小猪佩奇,冲,快乐,动图,chong", "013PigPecs_小猪佩奇👑BQB/小猪佩奇10.gif", 110),
                new MemeSeedItem("奥特曼比心", "奥特曼,比心,光,搞笑,动图,aoteman", "043Altman_奥特曼BQB/奥特曼1.gif", 108),
                new MemeSeedItem("相信光吗", "奥特曼,相信光,加油,aoteman", "043Altman_奥特曼BQB/奥特曼2.jpg", 106),
                new MemeSeedItem("单身狗异常", "程序员,bug,报错,异常,单身狗,chengxuyuan", "024Programmer_程序员👩🏿‍💻👨🏾‍💻👩🏼‍💻👨🏽‍💻👩🏻‍💻👩🏻‍💻👨‍💻‍BQB/单身狗异常.JPG", 104),
                new MemeSeedItem("滑稽大佬", "滑稽,斜眼笑,懂的都懂,动图,huaji", "001Funny_滑稽大佬😏BQB/0.gif", 102)
        );
    }
}
