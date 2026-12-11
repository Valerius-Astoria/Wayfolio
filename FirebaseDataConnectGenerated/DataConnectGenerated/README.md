This Swift package contains the generated Swift code for the connector `example`.

You can use this package by adding it as a local Swift package dependency in your project.

# Accessing the connector

Add the necessary imports

```
import FirebaseDataConnect
import DataConnectGenerated

```

The connector can be accessed using the following code:

```
let connector = DataConnect.exampleConnector

```


## Connecting to the local Emulator
By default, the connector will connect to the production service.

To connect to the emulator, you can use the following code, which can be called from the `init` function of your SwiftUI app

```
connector.useEmulator()
```

# Queries

## GetMyProfileQuery


### Using the Query Reference
```
struct MyView: View {
   var getMyProfileQueryRef = DataConnect.exampleConnector.getMyProfileQuery.ref(...)

  var body: some View {
    VStack {
      if let data = getMyProfileQueryRef.data {
        // use data in View
      }
      else {
        Text("Loading...")
      }
    }
    .task {
        do {
          let _ = try await getMyProfileQueryRef.execute()
        } catch {
        }
      }
  }
}
```

### One-shot execute
```
DataConnect.exampleConnector.getMyProfileQuery.execute(...)
```


## GetPublicUserProfileQuery
### Variables
#### Required
```swift

let userId: String = ...
```




### Using the Query Reference
```
struct MyView: View {
   var getPublicUserProfileQueryRef = DataConnect.exampleConnector.getPublicUserProfileQuery.ref(...)

  var body: some View {
    VStack {
      if let data = getPublicUserProfileQueryRef.data {
        // use data in View
      }
      else {
        Text("Loading...")
      }
    }
    .task {
        do {
          let _ = try await getPublicUserProfileQueryRef.execute()
        } catch {
        }
      }
  }
}
```

### One-shot execute
```
DataConnect.exampleConnector.getPublicUserProfileQuery.execute(...)
```


## GetMyAdventuresQuery
### Variables


#### Optional
```swift

let limit: Int = ...
let offset: Int = ...
```



### Using the Query Reference
```
struct MyView: View {
   var getMyAdventuresQueryRef = DataConnect.exampleConnector.getMyAdventuresQuery.ref(...)

  var body: some View {
    VStack {
      if let data = getMyAdventuresQueryRef.data {
        // use data in View
      }
      else {
        Text("Loading...")
      }
    }
    .task {
        do {
          let _ = try await getMyAdventuresQueryRef.execute()
        } catch {
        }
      }
  }
}
```

### One-shot execute
```
DataConnect.exampleConnector.getMyAdventuresQuery.execute(...)
```


## BrowsePublicAdventuresQuery
### Variables


#### Optional
```swift

let limit: Int = ...
let offset: Int = ...
```



### Using the Query Reference
```
struct MyView: View {
   var browsePublicAdventuresQueryRef = DataConnect.exampleConnector.browsePublicAdventuresQuery.ref(...)

  var body: some View {
    VStack {
      if let data = browsePublicAdventuresQueryRef.data {
        // use data in View
      }
      else {
        Text("Loading...")
      }
    }
    .task {
        do {
          let _ = try await browsePublicAdventuresQueryRef.execute()
        } catch {
        }
      }
  }
}
```

### One-shot execute
```
DataConnect.exampleConnector.browsePublicAdventuresQuery.execute(...)
```


## GetMyAdventureOverviewQuery
### Variables
#### Required
```swift

let id: UUID = ...
```




### Using the Query Reference
```
struct MyView: View {
   var getMyAdventureOverviewQueryRef = DataConnect.exampleConnector.getMyAdventureOverviewQuery.ref(...)

  var body: some View {
    VStack {
      if let data = getMyAdventureOverviewQueryRef.data {
        // use data in View
      }
      else {
        Text("Loading...")
      }
    }
    .task {
        do {
          let _ = try await getMyAdventureOverviewQueryRef.execute()
        } catch {
        }
      }
  }
}
```

### One-shot execute
```
DataConnect.exampleConnector.getMyAdventureOverviewQuery.execute(...)
```


## GetMyRouteDetailQuery
### Variables
#### Required
```swift

let routeId: UUID = ...
```




### Using the Query Reference
```
struct MyView: View {
   var getMyRouteDetailQueryRef = DataConnect.exampleConnector.getMyRouteDetailQuery.ref(...)

  var body: some View {
    VStack {
      if let data = getMyRouteDetailQueryRef.data {
        // use data in View
      }
      else {
        Text("Loading...")
      }
    }
    .task {
        do {
          let _ = try await getMyRouteDetailQueryRef.execute()
        } catch {
        }
      }
  }
}
```

### One-shot execute
```
DataConnect.exampleConnector.getMyRouteDetailQuery.execute(...)
```


## GetMyWaypointDetailQuery
### Variables
#### Required
```swift

let waypointId: UUID = ...
```




### Using the Query Reference
```
struct MyView: View {
   var getMyWaypointDetailQueryRef = DataConnect.exampleConnector.getMyWaypointDetailQuery.ref(...)

  var body: some View {
    VStack {
      if let data = getMyWaypointDetailQueryRef.data {
        // use data in View
      }
      else {
        Text("Loading...")
      }
    }
    .task {
        do {
          let _ = try await getMyWaypointDetailQueryRef.execute()
        } catch {
        }
      }
  }
}
```

### One-shot execute
```
DataConnect.exampleConnector.getMyWaypointDetailQuery.execute(...)
```


## GetMyClueDetailQuery
### Variables
#### Required
```swift

let clueId: UUID = ...
```




### Using the Query Reference
```
struct MyView: View {
   var getMyClueDetailQueryRef = DataConnect.exampleConnector.getMyClueDetailQuery.ref(...)

  var body: some View {
    VStack {
      if let data = getMyClueDetailQueryRef.data {
        // use data in View
      }
      else {
        Text("Loading...")
      }
    }
    .task {
        do {
          let _ = try await getMyClueDetailQueryRef.execute()
        } catch {
        }
      }
  }
}
```

### One-shot execute
```
DataConnect.exampleConnector.getMyClueDetailQuery.execute(...)
```


## GetPublicAdventureOverviewQuery
### Variables
#### Required
```swift

let id: UUID = ...
```




### Using the Query Reference
```
struct MyView: View {
   var getPublicAdventureOverviewQueryRef = DataConnect.exampleConnector.getPublicAdventureOverviewQuery.ref(...)

  var body: some View {
    VStack {
      if let data = getPublicAdventureOverviewQueryRef.data {
        // use data in View
      }
      else {
        Text("Loading...")
      }
    }
    .task {
        do {
          let _ = try await getPublicAdventureOverviewQueryRef.execute()
        } catch {
        }
      }
  }
}
```

### One-shot execute
```
DataConnect.exampleConnector.getPublicAdventureOverviewQuery.execute(...)
```


## GetPublicRouteDetailQuery
### Variables
#### Required
```swift

let routeId: UUID = ...
```




### Using the Query Reference
```
struct MyView: View {
   var getPublicRouteDetailQueryRef = DataConnect.exampleConnector.getPublicRouteDetailQuery.ref(...)

  var body: some View {
    VStack {
      if let data = getPublicRouteDetailQueryRef.data {
        // use data in View
      }
      else {
        Text("Loading...")
      }
    }
    .task {
        do {
          let _ = try await getPublicRouteDetailQueryRef.execute()
        } catch {
        }
      }
  }
}
```

### One-shot execute
```
DataConnect.exampleConnector.getPublicRouteDetailQuery.execute(...)
```


## GetPublicWaypointDetailQuery
### Variables
#### Required
```swift

let waypointId: UUID = ...
```




### Using the Query Reference
```
struct MyView: View {
   var getPublicWaypointDetailQueryRef = DataConnect.exampleConnector.getPublicWaypointDetailQuery.ref(...)

  var body: some View {
    VStack {
      if let data = getPublicWaypointDetailQueryRef.data {
        // use data in View
      }
      else {
        Text("Loading...")
      }
    }
    .task {
        do {
          let _ = try await getPublicWaypointDetailQueryRef.execute()
        } catch {
        }
      }
  }
}
```

### One-shot execute
```
DataConnect.exampleConnector.getPublicWaypointDetailQuery.execute(...)
```


## GetPublicClueDetailQuery
### Variables
#### Required
```swift

let clueId: UUID = ...
```




### Using the Query Reference
```
struct MyView: View {
   var getPublicClueDetailQueryRef = DataConnect.exampleConnector.getPublicClueDetailQuery.ref(...)

  var body: some View {
    VStack {
      if let data = getPublicClueDetailQueryRef.data {
        // use data in View
      }
      else {
        Text("Loading...")
      }
    }
    .task {
        do {
          let _ = try await getPublicClueDetailQueryRef.execute()
        } catch {
        }
      }
  }
}
```

### One-shot execute
```
DataConnect.exampleConnector.getPublicClueDetailQuery.execute(...)
```


# Mutations
## InitializeUserMutation

### Variables

#### Required
```swift

let username: String = ...
let nickname: String = ...
```
 

#### Optional
```swift

let motto: String = ...
let intro: String = ...
```

### One-shot execute
```
DataConnect.exampleConnector.initializeUserMutation.execute(...)
```

## UpdateMyProfileMutation

### Variables
 

#### Optional
```swift

let nickname: String = ...
let avatarUrl: String = ...
let motto: String = ...
let intro: String = ...
```

### One-shot execute
```
DataConnect.exampleConnector.updateMyProfileMutation.execute(...)
```

## CreateAdventureMutation

### Variables

#### Required
```swift

let name: String = ...
let types: AdventureType = ...
let dayCount: Int = ...
```
 

#### Optional
```swift

let brief: String = ...
let intro: String = ...
let image: String = ...
```

### One-shot execute
```
DataConnect.exampleConnector.createAdventureMutation.execute(...)
```

## UpdateAdventureMutation

### Variables

#### Required
```swift

let id: UUID = ...
```
 

#### Optional
```swift

let name: String = ...
let types: AdventureType = ...
let dayCount: Int = ...
let brief: String = ...
let intro: String = ...
let image: String = ...
```

### One-shot execute
```
DataConnect.exampleConnector.updateAdventureMutation.execute(...)
```

## DeleteAdventureMutation

### Variables

#### Required
```swift

let id: UUID = ...
```
 

### One-shot execute
```
DataConnect.exampleConnector.deleteAdventureMutation.execute(...)
```

## PublishAdventureMutation

### Variables

#### Required
```swift

let id: UUID = ...
```
 

### One-shot execute
```
DataConnect.exampleConnector.publishAdventureMutation.execute(...)
```

## MakeAdventurePrivateMutation

### Variables

#### Required
```swift

let id: UUID = ...
```
 

### One-shot execute
```
DataConnect.exampleConnector.makeAdventurePrivateMutation.execute(...)
```

## ArchiveAdventureMutation

### Variables

#### Required
```swift

let id: UUID = ...
```
 

### One-shot execute
```
DataConnect.exampleConnector.archiveAdventureMutation.execute(...)
```

## CreateWaypointMutation

### Variables

#### Required
```swift

let routeId: UUID = ...
let applePlaceId: String = ...
let icon: String = ...
```
 

#### Optional
```swift

let displayName: String = ...
let intro: String = ...
```

### One-shot execute
```
DataConnect.exampleConnector.createWaypointMutation.execute(...)
```

## CheckInWaypointMutation

### Variables

#### Required
```swift

let waypointId: UUID = ...
let checkInOperationId: UUID = ...
```
 

### One-shot execute
```
DataConnect.exampleConnector.checkInWaypointMutation.execute(...)
```

## DeleteWaypointMutation

### Variables

#### Required
```swift

let waypointId: UUID = ...
```
 

### One-shot execute
```
DataConnect.exampleConnector.deleteWaypointMutation.execute(...)
```

## ReorderWaypointsMutation

### Variables

#### Required
```swift

let routeId: UUID = ...
let waypointIds: UUID = ...
```
 

### One-shot execute
```
DataConnect.exampleConnector.reorderWaypointsMutation.execute(...)
```

## UpdateWaypointMutation

### Variables

#### Required
```swift

let id: UUID = ...
```
 

#### Optional
```swift

let displayName: String = ...
let icon: String = ...
let intro: String = ...
let startTime: String = ...
let endTime: String = ...
let checkInRadius: Double = ...
```

### One-shot execute
```
DataConnect.exampleConnector.updateWaypointMutation.execute(...)
```

## UpdatePointLegMutation

### Variables

#### Required
```swift

let pointLegId: UUID = ...
```
 

#### Optional
```swift

let transportType: TransportType = ...
let expectedTravelTime: Int = ...
let distance: Int = ...
```

### One-shot execute
```
DataConnect.exampleConnector.updatePointLegMutation.execute(...)
```

## CreateClueMutation

### Variables

#### Required
```swift

let routeWaypointId: UUID = ...
let name: String = ...
let detail: String = ...
```
 

#### Optional
```swift

let brief: String = ...
```

### One-shot execute
```
DataConnect.exampleConnector.createClueMutation.execute(...)
```

## CreateLocationConditionMutation

### Variables

#### Required
```swift

let clueId: UUID = ...
let latitude: Double = ...
let longitude: Double = ...
```
 

### One-shot execute
```
DataConnect.exampleConnector.createLocationConditionMutation.execute(...)
```

## UpdateLocationConditionMutation

### Variables

#### Required
```swift

let conditionId: UUID = ...
```
 

#### Optional
```swift

let latitude: Double = ...
let longitude: Double = ...
let radius: Double = ...
let guide: String = ...
```

### One-shot execute
```
DataConnect.exampleConnector.updateLocationConditionMutation.execute(...)
```

## DeleteLocationConditionMutation

### Variables

#### Required
```swift

let conditionId: UUID = ...
```
 

### One-shot execute
```
DataConnect.exampleConnector.deleteLocationConditionMutation.execute(...)
```

## CompleteLocationConditionMutation

### Variables

#### Required
```swift

let conditionId: UUID = ...
```
 

### One-shot execute
```
DataConnect.exampleConnector.completeLocationConditionMutation.execute(...)
```

## CompleteClueMutation

### Variables

#### Required
```swift

let clueId: UUID = ...
```
 

### One-shot execute
```
DataConnect.exampleConnector.completeClueMutation.execute(...)
```

## UpdateClueMutation

### Variables

#### Required
```swift

let clueId: UUID = ...
```
 

#### Optional
```swift

let name: String = ...
let detail: String = ...
let brief: String = ...
```

### One-shot execute
```
DataConnect.exampleConnector.updateClueMutation.execute(...)
```

## DeleteClueMutation

### Variables

#### Required
```swift

let clueId: UUID = ...
```
 

### One-shot execute
```
DataConnect.exampleConnector.deleteClueMutation.execute(...)
```

## ReorderCluesMutation

### Variables

#### Required
```swift

let routeWaypointId: UUID = ...
let clueIds: UUID = ...
```
 

### One-shot execute
```
DataConnect.exampleConnector.reorderCluesMutation.execute(...)
```

## CreateNoteMutation

### Variables

#### Required
```swift

let adventureId: UUID = ...
let icon: String = ...
let body: String = ...
```
 

### One-shot execute
```
DataConnect.exampleConnector.createNoteMutation.execute(...)
```

## UpdateNoteMutation

### Variables

#### Required
```swift

let noteId: UUID = ...
```
 

#### Optional
```swift

let icon: String = ...
let body: String = ...
```

### One-shot execute
```
DataConnect.exampleConnector.updateNoteMutation.execute(...)
```

## DeleteNoteMutation

### Variables

#### Required
```swift

let noteId: UUID = ...
```
 

### One-shot execute
```
DataConnect.exampleConnector.deleteNoteMutation.execute(...)
```

## ReorderNotesMutation

### Variables

#### Required
```swift

let adventureId: UUID = ...
let noteIds: UUID = ...
```
 

### One-shot execute
```
DataConnect.exampleConnector.reorderNotesMutation.execute(...)
```

## CreateRouteMutation

### Variables

#### Required
```swift

let adventureId: UUID = ...
let name: String = ...
let day: Int = ...
```
 

#### Optional
```swift

let brief: String = ...
let intro: String = ...
let defaultTransportType: TransportType = ...
```

### One-shot execute
```
DataConnect.exampleConnector.createRouteMutation.execute(...)
```

## UpdateRouteMutation

### Variables

#### Required
```swift

let adventureId: UUID = ...
let id: UUID = ...
```
 

#### Optional
```swift

let name: String = ...
let brief: String = ...
let intro: String = ...
let defaultTransportType: TransportType = ...
```

### One-shot execute
```
DataConnect.exampleConnector.updateRouteMutation.execute(...)
```

## DeleteRouteMutation

### Variables

#### Required
```swift

let adventureId: UUID = ...
let id: UUID = ...
```
 

### One-shot execute
```
DataConnect.exampleConnector.deleteRouteMutation.execute(...)
```

## ReorderRoutesMutation

### Variables

#### Required
```swift

let adventureId: UUID = ...
let routes: AnyValue = ...
```
 

### One-shot execute
```
DataConnect.exampleConnector.reorderRoutesMutation.execute(...)
```

## CreatePhotoConditionMutation

### Variables

#### Required
```swift

let clueId: UUID = ...
let name: String = ...
let referenceImagePath: String = ...
```
 

#### Optional
```swift

let threshold: Double = ...
```

### One-shot execute
```
DataConnect.exampleConnector.createPhotoConditionMutation.execute(...)
```

## UpdatePhotoConditionMutation

### Variables

#### Required
```swift

let photoConditionId: UUID = ...
```
 

#### Optional
```swift

let name: String = ...
let referenceImagePath: String = ...
let threshold: Double = ...
```

### One-shot execute
```
DataConnect.exampleConnector.updatePhotoConditionMutation.execute(...)
```

## DeletePhotoConditionMutation

### Variables

#### Required
```swift

let photoConditionId: UUID = ...
```
 

### One-shot execute
```
DataConnect.exampleConnector.deletePhotoConditionMutation.execute(...)
```

## CompletePhotoConditionMutation

### Variables

#### Required
```swift

let photoConditionId: UUID = ...
```
 

### One-shot execute
```
DataConnect.exampleConnector.completePhotoConditionMutation.execute(...)
```

## CreateQuestionConditionMutation

### Variables

#### Required
```swift

let clueId: UUID = ...
let question: String = ...
let answer: String = ...
```
 

#### Optional
```swift

let hint: String = ...
```

### One-shot execute
```
DataConnect.exampleConnector.createQuestionConditionMutation.execute(...)
```

## UpdateQuestionConditionMutation

### Variables

#### Required
```swift

let questionConditionId: UUID = ...
```
 

#### Optional
```swift

let question: String = ...
let answer: String = ...
let hint: String = ...
```

### One-shot execute
```
DataConnect.exampleConnector.updateQuestionConditionMutation.execute(...)
```

## DeleteQuestionConditionMutation

### Variables

#### Required
```swift

let questionConditionId: UUID = ...
```
 

### One-shot execute
```
DataConnect.exampleConnector.deleteQuestionConditionMutation.execute(...)
```

## CompleteQuestionConditionMutation

### Variables

#### Required
```swift

let questionConditionId: UUID = ...
let response: String = ...
```
 

### One-shot execute
```
DataConnect.exampleConnector.completeQuestionConditionMutation.execute(...)
```

## CloneAdventureMutation

### Variables

#### Required
```swift

let sourceAdventureId: UUID = ...
```
 

### One-shot execute
```
DataConnect.exampleConnector.cloneAdventureMutation.execute(...)
```

