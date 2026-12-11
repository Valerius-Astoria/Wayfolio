
import Foundation

import FirebaseCore
import FirebaseDataConnect
public extension DataConnect {

  static let exampleConnector: ExampleConnector = {
    let cacheSettings = CacheSettings(storage: .persistent, maxAge: 0)
    let settings = DataConnectSettings(cacheSettings: cacheSettings)

    let dc = DataConnect.dataConnect(connectorConfig: ExampleConnector.connectorConfig, settings: settings, callerSDKType: .generated)
    return ExampleConnector(dataConnect: dc)
  }()

}

public class ExampleConnector {

  let dataConnect: DataConnect

  public static let connectorConfig = ConnectorConfig(serviceId: "wayfolio", location: "asia-east1", connector: "example")

  init(dataConnect: DataConnect) {
    self.dataConnect = dataConnect

    // init operations 
    self.initializeUserMutation = InitializeUserMutation(dataConnect: dataConnect)
    self.updateMyProfileMutation = UpdateMyProfileMutation(dataConnect: dataConnect)
    self.createAdventureMutation = CreateAdventureMutation(dataConnect: dataConnect)
    self.updateAdventureMutation = UpdateAdventureMutation(dataConnect: dataConnect)
    self.deleteAdventureMutation = DeleteAdventureMutation(dataConnect: dataConnect)
    self.publishAdventureMutation = PublishAdventureMutation(dataConnect: dataConnect)
    self.makeAdventurePrivateMutation = MakeAdventurePrivateMutation(dataConnect: dataConnect)
    self.archiveAdventureMutation = ArchiveAdventureMutation(dataConnect: dataConnect)
    self.createWaypointMutation = CreateWaypointMutation(dataConnect: dataConnect)
    self.checkInWaypointMutation = CheckInWaypointMutation(dataConnect: dataConnect)
    self.deleteWaypointMutation = DeleteWaypointMutation(dataConnect: dataConnect)
    self.reorderWaypointsMutation = ReorderWaypointsMutation(dataConnect: dataConnect)
    self.updateWaypointMutation = UpdateWaypointMutation(dataConnect: dataConnect)
    self.updatePointLegMutation = UpdatePointLegMutation(dataConnect: dataConnect)
    self.createClueMutation = CreateClueMutation(dataConnect: dataConnect)
    self.createLocationConditionMutation = CreateLocationConditionMutation(dataConnect: dataConnect)
    self.updateLocationConditionMutation = UpdateLocationConditionMutation(dataConnect: dataConnect)
    self.deleteLocationConditionMutation = DeleteLocationConditionMutation(dataConnect: dataConnect)
    self.completeLocationConditionMutation = CompleteLocationConditionMutation(dataConnect: dataConnect)
    self.completeClueMutation = CompleteClueMutation(dataConnect: dataConnect)
    self.updateClueMutation = UpdateClueMutation(dataConnect: dataConnect)
    self.deleteClueMutation = DeleteClueMutation(dataConnect: dataConnect)
    self.reorderCluesMutation = ReorderCluesMutation(dataConnect: dataConnect)
    self.createNoteMutation = CreateNoteMutation(dataConnect: dataConnect)
    self.updateNoteMutation = UpdateNoteMutation(dataConnect: dataConnect)
    self.deleteNoteMutation = DeleteNoteMutation(dataConnect: dataConnect)
    self.reorderNotesMutation = ReorderNotesMutation(dataConnect: dataConnect)
    self.createRouteMutation = CreateRouteMutation(dataConnect: dataConnect)
    self.updateRouteMutation = UpdateRouteMutation(dataConnect: dataConnect)
    self.deleteRouteMutation = DeleteRouteMutation(dataConnect: dataConnect)
    self.reorderRoutesMutation = ReorderRoutesMutation(dataConnect: dataConnect)
    self.createPhotoConditionMutation = CreatePhotoConditionMutation(dataConnect: dataConnect)
    self.updatePhotoConditionMutation = UpdatePhotoConditionMutation(dataConnect: dataConnect)
    self.deletePhotoConditionMutation = DeletePhotoConditionMutation(dataConnect: dataConnect)
    self.completePhotoConditionMutation = CompletePhotoConditionMutation(dataConnect: dataConnect)
    self.createQuestionConditionMutation = CreateQuestionConditionMutation(dataConnect: dataConnect)
    self.updateQuestionConditionMutation = UpdateQuestionConditionMutation(dataConnect: dataConnect)
    self.deleteQuestionConditionMutation = DeleteQuestionConditionMutation(dataConnect: dataConnect)
    self.completeQuestionConditionMutation = CompleteQuestionConditionMutation(dataConnect: dataConnect)
    self.cloneAdventureMutation = CloneAdventureMutation(dataConnect: dataConnect)
    self.getMyProfileQuery = GetMyProfileQuery(dataConnect: dataConnect)
    self.getPublicUserProfileQuery = GetPublicUserProfileQuery(dataConnect: dataConnect)
    self.getMyAdventuresQuery = GetMyAdventuresQuery(dataConnect: dataConnect)
    self.browsePublicAdventuresQuery = BrowsePublicAdventuresQuery(dataConnect: dataConnect)
    self.getMyAdventureOverviewQuery = GetMyAdventureOverviewQuery(dataConnect: dataConnect)
    self.getMyRouteDetailQuery = GetMyRouteDetailQuery(dataConnect: dataConnect)
    self.getMyWaypointDetailQuery = GetMyWaypointDetailQuery(dataConnect: dataConnect)
    self.getMyClueDetailQuery = GetMyClueDetailQuery(dataConnect: dataConnect)
    self.getPublicAdventureOverviewQuery = GetPublicAdventureOverviewQuery(dataConnect: dataConnect)
    self.getPublicRouteDetailQuery = GetPublicRouteDetailQuery(dataConnect: dataConnect)
    self.getPublicWaypointDetailQuery = GetPublicWaypointDetailQuery(dataConnect: dataConnect)
    self.getPublicClueDetailQuery = GetPublicClueDetailQuery(dataConnect: dataConnect)
    
  }

  public func useEmulator(host: String = DataConnect.EmulatorDefaults.host, port: Int = DataConnect.EmulatorDefaults.port) {
    self.dataConnect.useEmulator(host: host, port: port)
  }

  // MARK: Operations
public let initializeUserMutation: InitializeUserMutation
public let updateMyProfileMutation: UpdateMyProfileMutation
public let createAdventureMutation: CreateAdventureMutation
public let updateAdventureMutation: UpdateAdventureMutation
public let deleteAdventureMutation: DeleteAdventureMutation
public let publishAdventureMutation: PublishAdventureMutation
public let makeAdventurePrivateMutation: MakeAdventurePrivateMutation
public let archiveAdventureMutation: ArchiveAdventureMutation
public let createWaypointMutation: CreateWaypointMutation
public let checkInWaypointMutation: CheckInWaypointMutation
public let deleteWaypointMutation: DeleteWaypointMutation
public let reorderWaypointsMutation: ReorderWaypointsMutation
public let updateWaypointMutation: UpdateWaypointMutation
public let updatePointLegMutation: UpdatePointLegMutation
public let createClueMutation: CreateClueMutation
public let createLocationConditionMutation: CreateLocationConditionMutation
public let updateLocationConditionMutation: UpdateLocationConditionMutation
public let deleteLocationConditionMutation: DeleteLocationConditionMutation
public let completeLocationConditionMutation: CompleteLocationConditionMutation
public let completeClueMutation: CompleteClueMutation
public let updateClueMutation: UpdateClueMutation
public let deleteClueMutation: DeleteClueMutation
public let reorderCluesMutation: ReorderCluesMutation
public let createNoteMutation: CreateNoteMutation
public let updateNoteMutation: UpdateNoteMutation
public let deleteNoteMutation: DeleteNoteMutation
public let reorderNotesMutation: ReorderNotesMutation
public let createRouteMutation: CreateRouteMutation
public let updateRouteMutation: UpdateRouteMutation
public let deleteRouteMutation: DeleteRouteMutation
public let reorderRoutesMutation: ReorderRoutesMutation
public let createPhotoConditionMutation: CreatePhotoConditionMutation
public let updatePhotoConditionMutation: UpdatePhotoConditionMutation
public let deletePhotoConditionMutation: DeletePhotoConditionMutation
public let completePhotoConditionMutation: CompletePhotoConditionMutation
public let createQuestionConditionMutation: CreateQuestionConditionMutation
public let updateQuestionConditionMutation: UpdateQuestionConditionMutation
public let deleteQuestionConditionMutation: DeleteQuestionConditionMutation
public let completeQuestionConditionMutation: CompleteQuestionConditionMutation
public let cloneAdventureMutation: CloneAdventureMutation
public let getMyProfileQuery: GetMyProfileQuery
public let getPublicUserProfileQuery: GetPublicUserProfileQuery
public let getMyAdventuresQuery: GetMyAdventuresQuery
public let browsePublicAdventuresQuery: BrowsePublicAdventuresQuery
public let getMyAdventureOverviewQuery: GetMyAdventureOverviewQuery
public let getMyRouteDetailQuery: GetMyRouteDetailQuery
public let getMyWaypointDetailQuery: GetMyWaypointDetailQuery
public let getMyClueDetailQuery: GetMyClueDetailQuery
public let getPublicAdventureOverviewQuery: GetPublicAdventureOverviewQuery
public let getPublicRouteDetailQuery: GetPublicRouteDetailQuery
public let getPublicWaypointDetailQuery: GetPublicWaypointDetailQuery
public let getPublicClueDetailQuery: GetPublicClueDetailQuery


}
