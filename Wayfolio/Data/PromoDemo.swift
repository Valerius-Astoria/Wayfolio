#if DEBUG && targetEnvironment(simulator)
import MapKit
import SwiftData
import SwiftUI

/// Local-only data and launch destinations for the recording kit in video/.
@MainActor
enum PromoDemo {
    enum Screen: String { case explore, adventure, route, clue, profile }

    static func makeContainer(screen: Screen, map: MapModel) throws -> ModelContainer {
        let container = try ModelContainer(
            for: Adventure.self, Clue.self, PointLeg.self, Route.self, User.self, Waypoint.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let context = container.mainContext
        let assets = URL.documentsDirectory.appending(path: "WayfolioPromo")
        let author = User(
            uid: User.previewUID, nickname: "林小路",
            intro: "把熟悉的街巷编成周末冒险。第一站，从上海豫园开始。",
            avatar: try? Data(contentsOf: assets.appending(path: "lin-avatar.png")),
            motto: "顺着线索，慢慢走。"
        )
        let adventure = Adventure(
            title: "豫园寻踪", subtitle: "沿着茶香，找回旧城的三条线索",
            intro: "一封没有署名的信，把你带到豫园。穿过九曲桥，留意湖上的倒影和门前的石狮，再去老街寻找信的下半句。",
            types: [.novel], cover: try? Data(contentsOf: assets.appending(path: "yuyuan-cover.jpg")),
            owner: author, creator: author
        )
        adventure.isPublished = true
        author.pinnedAdventureIDs = [adventure.id]
        let route = Route(name: "从九曲桥到老街", brief: "3 个途经点 · 上海黄浦", intro: "沿水边走进园林，最后在老街收集答案。", on: 1, in: adventure)
        let bridge = Waypoint(
            name: "九曲桥", icon: "water.waves", intro: "站在桥上，找到倒映在水里的亭子。",
            schedule: Schedule(startHour: 9, startMinute: 30, endHour: 10, endMinute: 0),
            latitude: 31.226453, longitude: 121.491538, order: 0, route: route
        )
        let hall = Waypoint(
            name: "仰山堂", icon: "building.columns", intro: "留意门前石狮的姿态。",
            schedule: Schedule(startHour: 10, startMinute: 10, endHour: 10, endMinute: 45),
            latitude: 31.227417, longitude: 121.492055, order: 1, route: route
        )
        let street = Waypoint(
            name: "上海老街", icon: "storefront", intro: "在街巷里找到一块带回忆的招牌。",
            schedule: Schedule(startHour: 11, startMinute: 0, endHour: 11, endMinute: 30),
            latitude: 31.224617, longitude: 121.489316, order: 2, route: route
        )
        let clue = Clue(
            clueName: "水中的第二座亭子", brief: "真正的亭子只有一座。",
            detail: "走到九曲桥的转角，低头看看水面。信上的那座亭子，藏在倒影里。",
            icon: "magnifyingglass",
            question: QuestionCondition(question: "另一座亭子藏在哪里？", answer: "倒影", hint: "看看桥下的水。"),
            waypoint: bridge, order: 0
        )
        let lions = Clue(clueName: "守门的石狮", detail: "找到爪下踩球的石狮。", icon: "pawprint", waypoint: hall, order: 0)
        let sign = Clue(clueName: "老街的招牌", detail: "选一块喜欢的招牌，把它写进自己的冒险笔记。", icon: "signpost.right", waypoint: street, order: 0)
        context.insert(author)
        context.insert(adventure)
        context.insert(route)
        context.insert(bridge)
        context.insert(hall)
        context.insert(street)
        context.insert(clue)
        context.insert(lions)
        context.insert(sign)
        try context.save()

        map.select(adventure)
        switch screen {
        case .explore:
            break
        case .adventure:
            map.sheetDetent = .large
            map.navigationPath.append(adventure)
        case .route, .clue:
            let navigation = RouteNavigation(route: route)
            map.navigationPath.append(adventure)
            map.navigationPath.append(RoutePage.route(navigation))
            map.select(route)
            if screen == .clue {
                navigation.select(bridge)
                map.navigationPath.append(RoutePage.waypoint(navigation))
                map.navigationPath.append(clue)
                map.sheetDetent = .large
            }
        case .profile:
            map.selectedSheetTab = .user
            map.sheetDetent = .large
        }
        return container
    }
}
#endif
