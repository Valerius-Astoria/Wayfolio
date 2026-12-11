import Foundation

import FirebaseCore
import FirebaseDataConnect




















// MARK: Common Enums

public enum OrderDirection: String, Codable, Sendable {
  case ASC = "ASC"
  case DESC = "DESC"
  }

public enum SearchQueryFormat: String, Codable, Sendable {
  case QUERY = "QUERY"
  case PLAIN = "PLAIN"
  case PHRASE = "PHRASE"
  case ADVANCED = "ADVANCED"
  }


// MARK: Connector Enums

public enum AdventureLifecycleStatus: Codable, Equatable, Hashable, RawRepresentable, Sendable {
  public typealias RawValue = String

  case DRAFT
  case ACTIVE
  case ARCHIVED
  
  case _UNKNOWN(String) /// Sending _UNKNOWN as a Variable to server in a mutation is an error.

  public var rawValue: String {
    switch self {
    case .DRAFT: return "DRAFT"
    case .ACTIVE: return "ACTIVE"
    case .ARCHIVED: return "ARCHIVED"
    case ._UNKNOWN(let value): return value
    }
  }

  public init?(rawValue: String) {
    switch rawValue {
    case "DRAFT": self = .DRAFT
    case "ACTIVE": self = .ACTIVE
    case "ARCHIVED": self = .ARCHIVED
    default: self = ._UNKNOWN(rawValue)
    }
  }

  public init(from decoder: Decoder) throws {
    let value = try decoder.singleValueContainer().decode(String.self)

    if let _self = AdventureLifecycleStatus(rawValue: value) {
      self = _self
    } else {
      self = ._UNKNOWN(value)
    }
  }

  public func encode(to encoder: Encoder) throws {
    var container = encoder.singleValueContainer()
    switch self {
    case ._UNKNOWN(_): try container.encode("_UNKNOWN")
    default: try container.encode(rawValue)
    }
  }

  public static func == (lhs: AdventureLifecycleStatus, rhs: AdventureLifecycleStatus) -> Bool {
    return lhs.rawValue == rhs.rawValue
  }

  public func hash(into hasher: inout Hasher) {
    hasher.combine(rawValue)
  }
}

public enum AdventureType: Codable, Equatable, Hashable, RawRepresentable, Sendable {
  public typealias RawValue = String

  case HIKING
  case CITY_WALK
  case FESTIVAL
  case PILGRIMAGE
  
  case _UNKNOWN(String) /// Sending _UNKNOWN as a Variable to server in a mutation is an error.

  public var rawValue: String {
    switch self {
    case .HIKING: return "HIKING"
    case .CITY_WALK: return "CITY_WALK"
    case .FESTIVAL: return "FESTIVAL"
    case .PILGRIMAGE: return "PILGRIMAGE"
    case ._UNKNOWN(let value): return value
    }
  }

  public init?(rawValue: String) {
    switch rawValue {
    case "HIKING": self = .HIKING
    case "CITY_WALK": self = .CITY_WALK
    case "FESTIVAL": self = .FESTIVAL
    case "PILGRIMAGE": self = .PILGRIMAGE
    default: self = ._UNKNOWN(rawValue)
    }
  }

  public init(from decoder: Decoder) throws {
    let value = try decoder.singleValueContainer().decode(String.self)

    if let _self = AdventureType(rawValue: value) {
      self = _self
    } else {
      self = ._UNKNOWN(value)
    }
  }

  public func encode(to encoder: Encoder) throws {
    var container = encoder.singleValueContainer()
    switch self {
    case ._UNKNOWN(_): try container.encode("_UNKNOWN")
    default: try container.encode(rawValue)
    }
  }

  public static func == (lhs: AdventureType, rhs: AdventureType) -> Bool {
    return lhs.rawValue == rhs.rawValue
  }

  public func hash(into hasher: inout Hasher) {
    hasher.combine(rawValue)
  }
}

public enum AdventureVisibility: Codable, Equatable, Hashable, RawRepresentable, Sendable {
  public typealias RawValue = String

  case PRIVATE
  case PUBLIC
  
  case _UNKNOWN(String) /// Sending _UNKNOWN as a Variable to server in a mutation is an error.

  public var rawValue: String {
    switch self {
    case .PRIVATE: return "PRIVATE"
    case .PUBLIC: return "PUBLIC"
    case ._UNKNOWN(let value): return value
    }
  }

  public init?(rawValue: String) {
    switch rawValue {
    case "PRIVATE": self = .PRIVATE
    case "PUBLIC": self = .PUBLIC
    default: self = ._UNKNOWN(rawValue)
    }
  }

  public init(from decoder: Decoder) throws {
    let value = try decoder.singleValueContainer().decode(String.self)

    if let _self = AdventureVisibility(rawValue: value) {
      self = _self
    } else {
      self = ._UNKNOWN(value)
    }
  }

  public func encode(to encoder: Encoder) throws {
    var container = encoder.singleValueContainer()
    switch self {
    case ._UNKNOWN(_): try container.encode("_UNKNOWN")
    default: try container.encode(rawValue)
    }
  }

  public static func == (lhs: AdventureVisibility, rhs: AdventureVisibility) -> Bool {
    return lhs.rawValue == rhs.rawValue
  }

  public func hash(into hasher: inout Hasher) {
    hasher.combine(rawValue)
  }
}

public enum ProgressStatus: Codable, Equatable, Hashable, RawRepresentable, Sendable {
  public typealias RawValue = String

  case NOT_STARTED
  case IN_PROGRESS
  case COMPLETED
  
  case _UNKNOWN(String) /// Sending _UNKNOWN as a Variable to server in a mutation is an error.

  public var rawValue: String {
    switch self {
    case .NOT_STARTED: return "NOT_STARTED"
    case .IN_PROGRESS: return "IN_PROGRESS"
    case .COMPLETED: return "COMPLETED"
    case ._UNKNOWN(let value): return value
    }
  }

  public init?(rawValue: String) {
    switch rawValue {
    case "NOT_STARTED": self = .NOT_STARTED
    case "IN_PROGRESS": self = .IN_PROGRESS
    case "COMPLETED": self = .COMPLETED
    default: self = ._UNKNOWN(rawValue)
    }
  }

  public init(from decoder: Decoder) throws {
    let value = try decoder.singleValueContainer().decode(String.self)

    if let _self = ProgressStatus(rawValue: value) {
      self = _self
    } else {
      self = ._UNKNOWN(value)
    }
  }

  public func encode(to encoder: Encoder) throws {
    var container = encoder.singleValueContainer()
    switch self {
    case ._UNKNOWN(_): try container.encode("_UNKNOWN")
    default: try container.encode(rawValue)
    }
  }

  public static func == (lhs: ProgressStatus, rhs: ProgressStatus) -> Bool {
    return lhs.rawValue == rhs.rawValue
  }

  public func hash(into hasher: inout Hasher) {
    hasher.combine(rawValue)
  }
}

public enum TransportType: Codable, Equatable, Hashable, RawRepresentable, Sendable {
  public typealias RawValue = String

  case WALKING
  case CYCLING
  case AUTOMOBILE
  case TRANSIT
  
  case _UNKNOWN(String) /// Sending _UNKNOWN as a Variable to server in a mutation is an error.

  public var rawValue: String {
    switch self {
    case .WALKING: return "WALKING"
    case .CYCLING: return "CYCLING"
    case .AUTOMOBILE: return "AUTOMOBILE"
    case .TRANSIT: return "TRANSIT"
    case ._UNKNOWN(let value): return value
    }
  }

  public init?(rawValue: String) {
    switch rawValue {
    case "WALKING": self = .WALKING
    case "CYCLING": self = .CYCLING
    case "AUTOMOBILE": self = .AUTOMOBILE
    case "TRANSIT": self = .TRANSIT
    default: self = ._UNKNOWN(rawValue)
    }
  }

  public init(from decoder: Decoder) throws {
    let value = try decoder.singleValueContainer().decode(String.self)

    if let _self = TransportType(rawValue: value) {
      self = _self
    } else {
      self = ._UNKNOWN(value)
    }
  }

  public func encode(to encoder: Encoder) throws {
    var container = encoder.singleValueContainer()
    switch self {
    case ._UNKNOWN(_): try container.encode("_UNKNOWN")
    default: try container.encode(rawValue)
    }
  }

  public static func == (lhs: TransportType, rhs: TransportType) -> Bool {
    return lhs.rawValue == rhs.rawValue
  }

  public func hash(into hasher: inout Hasher) {
    hasher.combine(rawValue)
  }
}

// End enum definitions









public class InitializeUserMutation{

  let dataConnect: DataConnect

  init(dataConnect: DataConnect) {
    self.dataConnect = dataConnect
  }

  public static let OperationName = "InitializeUser"

  public typealias Ref = MutationRef<InitializeUserMutation.Data,InitializeUserMutation.Variables>

  public struct Variables: OperationVariable {
  
        
        public var
username: String

  
        
        public var
nickname: String

  
        @OptionalVariable
        public var
motto: String?

  
        @OptionalVariable
        public var
intro: String?


    
    
    
    public init (
        
username: String
,
        
nickname: String

        
        
        ,
        _ optionalVars: ((inout Variables)->())? = nil
        ) {
        self.username = username
        self.nickname = nickname
        

        
        if let optionalVars {
            optionalVars(&self)
        }
        
    }

    public static func == (lhs: Variables, rhs: Variables) -> Bool {
      
        return lhs.username == rhs.username && 
              lhs.nickname == rhs.nickname && 
              lhs.motto == rhs.motto && 
              lhs.intro == rhs.intro
              
    }

    
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(username)
  
  hasher.combine(nickname)
  
  hasher.combine(motto)
  
  hasher.combine(intro)
  
}

    enum CodingKeys: String, CodingKey {
      
      case username
      
      case nickname
      
      case motto
      
      case intro
      
    }

    public func encode(to encoder: Encoder) throws {
      var container = encoder.container(keyedBy: CodingKeys.self)
      let codecHelper = CodecHelper<CodingKeys>()
      
      
      try codecHelper.encode(username, forKey: .username, container: &container)
      
      
      
      try codecHelper.encode(nickname, forKey: .nickname, container: &container)
      
      
      if $motto.isSet { 
      try codecHelper.encode(motto, forKey: .motto, container: &container)
      }
      
      if $intro.isSet { 
      try codecHelper.encode(intro, forKey: .intro, container: &container)
      }
      
    }

  }

  public struct Data: Decodable, Sendable {


public var 
user: AnyValue?

  }

  public func ref(
        
username: String
,
nickname: String

        
        ,
        _ optionalVars: ((inout InitializeUserMutation.Variables)->())? = nil
        ) -> MutationRef<InitializeUserMutation.Data,InitializeUserMutation.Variables>  {
        var variables = InitializeUserMutation.Variables(username:username,nickname:nickname)
        
        if let optionalVars {
            optionalVars(&variables)
        }
        

        let ref = dataConnect.mutation(name: "InitializeUser", variables: variables, resultsDataType:InitializeUserMutation.Data.self)
        return ref as MutationRef<InitializeUserMutation.Data,InitializeUserMutation.Variables>
   }

  @MainActor
   public func execute( 
        
username: String
,
nickname: String

        
        ,
        _ optionalVars: (@MainActor (inout InitializeUserMutation.Variables)->())? = nil
        ) async throws -> OperationResult<InitializeUserMutation.Data> {
        var variables = InitializeUserMutation.Variables(username:username,nickname:nickname)
        
        if let optionalVars {
            optionalVars(&variables)
        }
        

        let ref = dataConnect.mutation(name: "InitializeUser", variables: variables, resultsDataType:InitializeUserMutation.Data.self)
        
        return try await ref.execute()
        
   }
}






public class UpdateMyProfileMutation{

  let dataConnect: DataConnect

  init(dataConnect: DataConnect) {
    self.dataConnect = dataConnect
  }

  public static let OperationName = "UpdateMyProfile"

  public typealias Ref = MutationRef<UpdateMyProfileMutation.Data,UpdateMyProfileMutation.Variables>

  public struct Variables: OperationVariable {
  
        @OptionalVariable
        public var
nickname: String?

  
        @OptionalVariable
        public var
avatarUrl: String?

  
        @OptionalVariable
        public var
motto: String?

  
        @OptionalVariable
        public var
intro: String?


    
    
    
    public init (
        
        
        
        _ optionalVars: ((inout Variables)->())? = nil
        ) {
        

        
        if let optionalVars {
            optionalVars(&self)
        }
        
    }

    public static func == (lhs: Variables, rhs: Variables) -> Bool {
      
        return lhs.nickname == rhs.nickname && 
              lhs.avatarUrl == rhs.avatarUrl && 
              lhs.motto == rhs.motto && 
              lhs.intro == rhs.intro
              
    }

    
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(nickname)
  
  hasher.combine(avatarUrl)
  
  hasher.combine(motto)
  
  hasher.combine(intro)
  
}

    enum CodingKeys: String, CodingKey {
      
      case nickname
      
      case avatarUrl
      
      case motto
      
      case intro
      
    }

    public func encode(to encoder: Encoder) throws {
      var container = encoder.container(keyedBy: CodingKeys.self)
      let codecHelper = CodecHelper<CodingKeys>()
      
      if $nickname.isSet { 
      try codecHelper.encode(nickname, forKey: .nickname, container: &container)
      }
      
      if $avatarUrl.isSet { 
      try codecHelper.encode(avatarUrl, forKey: .avatarUrl, container: &container)
      }
      
      if $motto.isSet { 
      try codecHelper.encode(motto, forKey: .motto, container: &container)
      }
      
      if $intro.isSet { 
      try codecHelper.encode(intro, forKey: .intro, container: &container)
      }
      
    }

  }

  public struct Data: Decodable, Sendable {



public var 
user_update: UserKey?

  }

  public func ref(
        
        
        
        _ optionalVars: ((inout UpdateMyProfileMutation.Variables)->())? = nil
        ) -> MutationRef<UpdateMyProfileMutation.Data,UpdateMyProfileMutation.Variables>  {
        var variables = UpdateMyProfileMutation.Variables()
        
        if let optionalVars {
            optionalVars(&variables)
        }
        

        let ref = dataConnect.mutation(name: "UpdateMyProfile", variables: variables, resultsDataType:UpdateMyProfileMutation.Data.self)
        return ref as MutationRef<UpdateMyProfileMutation.Data,UpdateMyProfileMutation.Variables>
   }

  @MainActor
   public func execute( 
        
        
        
        _ optionalVars: (@MainActor (inout UpdateMyProfileMutation.Variables)->())? = nil
        ) async throws -> OperationResult<UpdateMyProfileMutation.Data> {
        var variables = UpdateMyProfileMutation.Variables()
        
        if let optionalVars {
            optionalVars(&variables)
        }
        

        let ref = dataConnect.mutation(name: "UpdateMyProfile", variables: variables, resultsDataType:UpdateMyProfileMutation.Data.self)
        
        return try await ref.execute()
        
   }
}






public class CreateAdventureMutation{

  let dataConnect: DataConnect

  init(dataConnect: DataConnect) {
    self.dataConnect = dataConnect
  }

  public static let OperationName = "CreateAdventure"

  public typealias Ref = MutationRef<CreateAdventureMutation.Data,CreateAdventureMutation.Variables>

  public struct Variables: OperationVariable {
  
        
        public var
name: String

  
        
        public var
types: [AdventureType]

  
        
        public var
dayCount: Int

  
        @OptionalVariable
        public var
brief: String?

  
        @OptionalVariable
        public var
intro: String?

  
        @OptionalVariable
        public var
image: String?


    
    
    
    public init (
        
name: String
,
        
types: [AdventureType]
,
        
dayCount: Int

        
        
        ,
        _ optionalVars: ((inout Variables)->())? = nil
        ) {
        self.name = name
        self.types = types
        self.dayCount = dayCount
        

        
        if let optionalVars {
            optionalVars(&self)
        }
        
    }

    public static func == (lhs: Variables, rhs: Variables) -> Bool {
      
        return lhs.name == rhs.name && 
              lhs.types == rhs.types && 
              lhs.dayCount == rhs.dayCount && 
              lhs.brief == rhs.brief && 
              lhs.intro == rhs.intro && 
              lhs.image == rhs.image
              
    }

    
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(name)
  
  hasher.combine(types)
  
  hasher.combine(dayCount)
  
  hasher.combine(brief)
  
  hasher.combine(intro)
  
  hasher.combine(image)
  
}

    enum CodingKeys: String, CodingKey {
      
      case name
      
      case types
      
      case dayCount
      
      case brief
      
      case intro
      
      case image
      
    }

    public func encode(to encoder: Encoder) throws {
      var container = encoder.container(keyedBy: CodingKeys.self)
      let codecHelper = CodecHelper<CodingKeys>()
      
      
      try codecHelper.encode(name, forKey: .name, container: &container)
      
      
      
      try codecHelper.encode(types, forKey: .types, container: &container)
      
      
      
      try codecHelper.encode(dayCount, forKey: .dayCount, container: &container)
      
      
      if $brief.isSet { 
      try codecHelper.encode(brief, forKey: .brief, container: &container)
      }
      
      if $intro.isSet { 
      try codecHelper.encode(intro, forKey: .intro, container: &container)
      }
      
      if $image.isSet { 
      try codecHelper.encode(image, forKey: .image, container: &container)
      }
      
    }

  }

  public struct Data: Decodable, Sendable {


public var 
adventure: AnyValue?

  }

  public func ref(
        
name: String
,
types: [AdventureType]
,
dayCount: Int

        
        ,
        _ optionalVars: ((inout CreateAdventureMutation.Variables)->())? = nil
        ) -> MutationRef<CreateAdventureMutation.Data,CreateAdventureMutation.Variables>  {
        var variables = CreateAdventureMutation.Variables(name:name,types:types,dayCount:dayCount)
        
        if let optionalVars {
            optionalVars(&variables)
        }
        

        let ref = dataConnect.mutation(name: "CreateAdventure", variables: variables, resultsDataType:CreateAdventureMutation.Data.self)
        return ref as MutationRef<CreateAdventureMutation.Data,CreateAdventureMutation.Variables>
   }

  @MainActor
   public func execute( 
        
name: String
,
types: [AdventureType]
,
dayCount: Int

        
        ,
        _ optionalVars: (@MainActor (inout CreateAdventureMutation.Variables)->())? = nil
        ) async throws -> OperationResult<CreateAdventureMutation.Data> {
        var variables = CreateAdventureMutation.Variables(name:name,types:types,dayCount:dayCount)
        
        if let optionalVars {
            optionalVars(&variables)
        }
        

        let ref = dataConnect.mutation(name: "CreateAdventure", variables: variables, resultsDataType:CreateAdventureMutation.Data.self)
        
        return try await ref.execute()
        
   }
}






public class UpdateAdventureMutation{

  let dataConnect: DataConnect

  init(dataConnect: DataConnect) {
    self.dataConnect = dataConnect
  }

  public static let OperationName = "UpdateAdventure"

  public typealias Ref = MutationRef<UpdateAdventureMutation.Data,UpdateAdventureMutation.Variables>

  public struct Variables: OperationVariable {
  
        
        public var
id: UUID

  
        @OptionalVariable
        public var
name: String?

  
        @OptionalVariable
        public var
types: [AdventureType]?

  
        @OptionalVariable
        public var
dayCount: Int?

  
        @OptionalVariable
        public var
brief: String?

  
        @OptionalVariable
        public var
intro: String?

  
        @OptionalVariable
        public var
image: String?


    
    
    
    public init (
        
id: UUID

        
        
        ,
        _ optionalVars: ((inout Variables)->())? = nil
        ) {
        self.id = id
        

        
        if let optionalVars {
            optionalVars(&self)
        }
        
    }

    public static func == (lhs: Variables, rhs: Variables) -> Bool {
      
        return lhs.id == rhs.id && 
              lhs.name == rhs.name && 
              lhs.types == rhs.types && 
              lhs.dayCount == rhs.dayCount && 
              lhs.brief == rhs.brief && 
              lhs.intro == rhs.intro && 
              lhs.image == rhs.image
              
    }

    
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(id)
  
  hasher.combine(name)
  
  hasher.combine(types)
  
  hasher.combine(dayCount)
  
  hasher.combine(brief)
  
  hasher.combine(intro)
  
  hasher.combine(image)
  
}

    enum CodingKeys: String, CodingKey {
      
      case id
      
      case name
      
      case types
      
      case dayCount
      
      case brief
      
      case intro
      
      case image
      
    }

    public func encode(to encoder: Encoder) throws {
      var container = encoder.container(keyedBy: CodingKeys.self)
      let codecHelper = CodecHelper<CodingKeys>()
      
      
      try codecHelper.encode(id, forKey: .id, container: &container)
      
      
      if $name.isSet { 
      try codecHelper.encode(name, forKey: .name, container: &container)
      }
      
      if $types.isSet { 
      try codecHelper.encode(types, forKey: .types, container: &container)
      }
      
      if $dayCount.isSet { 
      try codecHelper.encode(dayCount, forKey: .dayCount, container: &container)
      }
      
      if $brief.isSet { 
      try codecHelper.encode(brief, forKey: .brief, container: &container)
      }
      
      if $intro.isSet { 
      try codecHelper.encode(intro, forKey: .intro, container: &container)
      }
      
      if $image.isSet { 
      try codecHelper.encode(image, forKey: .image, container: &container)
      }
      
    }

  }

  public struct Data: Decodable, Sendable {


public var 
adventure: AnyValue?

  }

  public func ref(
        
id: UUID

        
        ,
        _ optionalVars: ((inout UpdateAdventureMutation.Variables)->())? = nil
        ) -> MutationRef<UpdateAdventureMutation.Data,UpdateAdventureMutation.Variables>  {
        var variables = UpdateAdventureMutation.Variables(id:id)
        
        if let optionalVars {
            optionalVars(&variables)
        }
        

        let ref = dataConnect.mutation(name: "UpdateAdventure", variables: variables, resultsDataType:UpdateAdventureMutation.Data.self)
        return ref as MutationRef<UpdateAdventureMutation.Data,UpdateAdventureMutation.Variables>
   }

  @MainActor
   public func execute( 
        
id: UUID

        
        ,
        _ optionalVars: (@MainActor (inout UpdateAdventureMutation.Variables)->())? = nil
        ) async throws -> OperationResult<UpdateAdventureMutation.Data> {
        var variables = UpdateAdventureMutation.Variables(id:id)
        
        if let optionalVars {
            optionalVars(&variables)
        }
        

        let ref = dataConnect.mutation(name: "UpdateAdventure", variables: variables, resultsDataType:UpdateAdventureMutation.Data.self)
        
        return try await ref.execute()
        
   }
}






public class DeleteAdventureMutation{

  let dataConnect: DataConnect

  init(dataConnect: DataConnect) {
    self.dataConnect = dataConnect
  }

  public static let OperationName = "DeleteAdventure"

  public typealias Ref = MutationRef<DeleteAdventureMutation.Data,DeleteAdventureMutation.Variables>

  public struct Variables: OperationVariable {
  
        
        public var
id: UUID


    
    
    
    public init (
        
id: UUID

        
        ) {
        self.id = id
        

        
    }

    public static func == (lhs: Variables, rhs: Variables) -> Bool {
      
        return lhs.id == rhs.id
              
    }

    
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(id)
  
}

    enum CodingKeys: String, CodingKey {
      
      case id
      
    }

    public func encode(to encoder: Encoder) throws {
      var container = encoder.container(keyedBy: CodingKeys.self)
      let codecHelper = CodecHelper<CodingKeys>()
      
      
      try codecHelper.encode(id, forKey: .id, container: &container)
      
      
    }

  }

  public struct Data: Decodable, Sendable {


public var 
adventure: AnyValue?

  }

  public func ref(
        
id: UUID

        ) -> MutationRef<DeleteAdventureMutation.Data,DeleteAdventureMutation.Variables>  {
        var variables = DeleteAdventureMutation.Variables(id:id)
        

        let ref = dataConnect.mutation(name: "DeleteAdventure", variables: variables, resultsDataType:DeleteAdventureMutation.Data.self)
        return ref as MutationRef<DeleteAdventureMutation.Data,DeleteAdventureMutation.Variables>
   }

  @MainActor
   public func execute( 
        
id: UUID

        ) async throws -> OperationResult<DeleteAdventureMutation.Data> {
        var variables = DeleteAdventureMutation.Variables(id:id)
        

        let ref = dataConnect.mutation(name: "DeleteAdventure", variables: variables, resultsDataType:DeleteAdventureMutation.Data.self)
        
        return try await ref.execute()
        
   }
}






public class PublishAdventureMutation{

  let dataConnect: DataConnect

  init(dataConnect: DataConnect) {
    self.dataConnect = dataConnect
  }

  public static let OperationName = "PublishAdventure"

  public typealias Ref = MutationRef<PublishAdventureMutation.Data,PublishAdventureMutation.Variables>

  public struct Variables: OperationVariable {
  
        
        public var
id: UUID


    
    
    
    public init (
        
id: UUID

        
        ) {
        self.id = id
        

        
    }

    public static func == (lhs: Variables, rhs: Variables) -> Bool {
      
        return lhs.id == rhs.id
              
    }

    
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(id)
  
}

    enum CodingKeys: String, CodingKey {
      
      case id
      
    }

    public func encode(to encoder: Encoder) throws {
      var container = encoder.container(keyedBy: CodingKeys.self)
      let codecHelper = CodecHelper<CodingKeys>()
      
      
      try codecHelper.encode(id, forKey: .id, container: &container)
      
      
    }

  }

  public struct Data: Decodable, Sendable {


public var 
adventure: AnyValue?

  }

  public func ref(
        
id: UUID

        ) -> MutationRef<PublishAdventureMutation.Data,PublishAdventureMutation.Variables>  {
        var variables = PublishAdventureMutation.Variables(id:id)
        

        let ref = dataConnect.mutation(name: "PublishAdventure", variables: variables, resultsDataType:PublishAdventureMutation.Data.self)
        return ref as MutationRef<PublishAdventureMutation.Data,PublishAdventureMutation.Variables>
   }

  @MainActor
   public func execute( 
        
id: UUID

        ) async throws -> OperationResult<PublishAdventureMutation.Data> {
        var variables = PublishAdventureMutation.Variables(id:id)
        

        let ref = dataConnect.mutation(name: "PublishAdventure", variables: variables, resultsDataType:PublishAdventureMutation.Data.self)
        
        return try await ref.execute()
        
   }
}






public class MakeAdventurePrivateMutation{

  let dataConnect: DataConnect

  init(dataConnect: DataConnect) {
    self.dataConnect = dataConnect
  }

  public static let OperationName = "MakeAdventurePrivate"

  public typealias Ref = MutationRef<MakeAdventurePrivateMutation.Data,MakeAdventurePrivateMutation.Variables>

  public struct Variables: OperationVariable {
  
        
        public var
id: UUID


    
    
    
    public init (
        
id: UUID

        
        ) {
        self.id = id
        

        
    }

    public static func == (lhs: Variables, rhs: Variables) -> Bool {
      
        return lhs.id == rhs.id
              
    }

    
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(id)
  
}

    enum CodingKeys: String, CodingKey {
      
      case id
      
    }

    public func encode(to encoder: Encoder) throws {
      var container = encoder.container(keyedBy: CodingKeys.self)
      let codecHelper = CodecHelper<CodingKeys>()
      
      
      try codecHelper.encode(id, forKey: .id, container: &container)
      
      
    }

  }

  public struct Data: Decodable, Sendable {


public var 
adventure: AnyValue?

  }

  public func ref(
        
id: UUID

        ) -> MutationRef<MakeAdventurePrivateMutation.Data,MakeAdventurePrivateMutation.Variables>  {
        var variables = MakeAdventurePrivateMutation.Variables(id:id)
        

        let ref = dataConnect.mutation(name: "MakeAdventurePrivate", variables: variables, resultsDataType:MakeAdventurePrivateMutation.Data.self)
        return ref as MutationRef<MakeAdventurePrivateMutation.Data,MakeAdventurePrivateMutation.Variables>
   }

  @MainActor
   public func execute( 
        
id: UUID

        ) async throws -> OperationResult<MakeAdventurePrivateMutation.Data> {
        var variables = MakeAdventurePrivateMutation.Variables(id:id)
        

        let ref = dataConnect.mutation(name: "MakeAdventurePrivate", variables: variables, resultsDataType:MakeAdventurePrivateMutation.Data.self)
        
        return try await ref.execute()
        
   }
}






public class ArchiveAdventureMutation{

  let dataConnect: DataConnect

  init(dataConnect: DataConnect) {
    self.dataConnect = dataConnect
  }

  public static let OperationName = "ArchiveAdventure"

  public typealias Ref = MutationRef<ArchiveAdventureMutation.Data,ArchiveAdventureMutation.Variables>

  public struct Variables: OperationVariable {
  
        
        public var
id: UUID


    
    
    
    public init (
        
id: UUID

        
        ) {
        self.id = id
        

        
    }

    public static func == (lhs: Variables, rhs: Variables) -> Bool {
      
        return lhs.id == rhs.id
              
    }

    
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(id)
  
}

    enum CodingKeys: String, CodingKey {
      
      case id
      
    }

    public func encode(to encoder: Encoder) throws {
      var container = encoder.container(keyedBy: CodingKeys.self)
      let codecHelper = CodecHelper<CodingKeys>()
      
      
      try codecHelper.encode(id, forKey: .id, container: &container)
      
      
    }

  }

  public struct Data: Decodable, Sendable {


public var 
adventure: AnyValue?

  }

  public func ref(
        
id: UUID

        ) -> MutationRef<ArchiveAdventureMutation.Data,ArchiveAdventureMutation.Variables>  {
        var variables = ArchiveAdventureMutation.Variables(id:id)
        

        let ref = dataConnect.mutation(name: "ArchiveAdventure", variables: variables, resultsDataType:ArchiveAdventureMutation.Data.self)
        return ref as MutationRef<ArchiveAdventureMutation.Data,ArchiveAdventureMutation.Variables>
   }

  @MainActor
   public func execute( 
        
id: UUID

        ) async throws -> OperationResult<ArchiveAdventureMutation.Data> {
        var variables = ArchiveAdventureMutation.Variables(id:id)
        

        let ref = dataConnect.mutation(name: "ArchiveAdventure", variables: variables, resultsDataType:ArchiveAdventureMutation.Data.self)
        
        return try await ref.execute()
        
   }
}






public class CreateWaypointMutation{

  let dataConnect: DataConnect

  init(dataConnect: DataConnect) {
    self.dataConnect = dataConnect
  }

  public static let OperationName = "CreateWaypoint"

  public typealias Ref = MutationRef<CreateWaypointMutation.Data,CreateWaypointMutation.Variables>

  public struct Variables: OperationVariable {
  
        
        public var
routeId: UUID

  
        
        public var
applePlaceId: String

  
        @OptionalVariable
        public var
displayName: String?

  
        
        public var
icon: String

  
        @OptionalVariable
        public var
intro: String?


    
    
    
    public init (
        
routeId: UUID
,
        
applePlaceId: String
,
        
icon: String

        
        
        ,
        _ optionalVars: ((inout Variables)->())? = nil
        ) {
        self.routeId = routeId
        self.applePlaceId = applePlaceId
        self.icon = icon
        

        
        if let optionalVars {
            optionalVars(&self)
        }
        
    }

    public static func == (lhs: Variables, rhs: Variables) -> Bool {
      
        return lhs.routeId == rhs.routeId && 
              lhs.applePlaceId == rhs.applePlaceId && 
              lhs.displayName == rhs.displayName && 
              lhs.icon == rhs.icon && 
              lhs.intro == rhs.intro
              
    }

    
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(routeId)
  
  hasher.combine(applePlaceId)
  
  hasher.combine(displayName)
  
  hasher.combine(icon)
  
  hasher.combine(intro)
  
}

    enum CodingKeys: String, CodingKey {
      
      case routeId
      
      case applePlaceId
      
      case displayName
      
      case icon
      
      case intro
      
    }

    public func encode(to encoder: Encoder) throws {
      var container = encoder.container(keyedBy: CodingKeys.self)
      let codecHelper = CodecHelper<CodingKeys>()
      
      
      try codecHelper.encode(routeId, forKey: .routeId, container: &container)
      
      
      
      try codecHelper.encode(applePlaceId, forKey: .applePlaceId, container: &container)
      
      
      if $displayName.isSet { 
      try codecHelper.encode(displayName, forKey: .displayName, container: &container)
      }
      
      
      try codecHelper.encode(icon, forKey: .icon, container: &container)
      
      
      if $intro.isSet { 
      try codecHelper.encode(intro, forKey: .intro, container: &container)
      }
      
    }

  }

  public struct Data: Decodable, Sendable {


public var 
waypoint: AnyValue?



public var 
pointLegCount: Int?

  }

  public func ref(
        
routeId: UUID
,
applePlaceId: String
,
icon: String

        
        ,
        _ optionalVars: ((inout CreateWaypointMutation.Variables)->())? = nil
        ) -> MutationRef<CreateWaypointMutation.Data,CreateWaypointMutation.Variables>  {
        var variables = CreateWaypointMutation.Variables(routeId:routeId,applePlaceId:applePlaceId,icon:icon)
        
        if let optionalVars {
            optionalVars(&variables)
        }
        

        let ref = dataConnect.mutation(name: "CreateWaypoint", variables: variables, resultsDataType:CreateWaypointMutation.Data.self)
        return ref as MutationRef<CreateWaypointMutation.Data,CreateWaypointMutation.Variables>
   }

  @MainActor
   public func execute( 
        
routeId: UUID
,
applePlaceId: String
,
icon: String

        
        ,
        _ optionalVars: (@MainActor (inout CreateWaypointMutation.Variables)->())? = nil
        ) async throws -> OperationResult<CreateWaypointMutation.Data> {
        var variables = CreateWaypointMutation.Variables(routeId:routeId,applePlaceId:applePlaceId,icon:icon)
        
        if let optionalVars {
            optionalVars(&variables)
        }
        

        let ref = dataConnect.mutation(name: "CreateWaypoint", variables: variables, resultsDataType:CreateWaypointMutation.Data.self)
        
        return try await ref.execute()
        
   }
}






public class CheckInWaypointMutation{

  let dataConnect: DataConnect

  init(dataConnect: DataConnect) {
    self.dataConnect = dataConnect
  }

  public static let OperationName = "CheckInWaypoint"

  public typealias Ref = MutationRef<CheckInWaypointMutation.Data,CheckInWaypointMutation.Variables>

  public struct Variables: OperationVariable {
  
        
        public var
waypointId: UUID

  
        
        public var
checkInOperationId: UUID


    
    
    
    public init (
        
waypointId: UUID
,
        
checkInOperationId: UUID

        
        ) {
        self.waypointId = waypointId
        self.checkInOperationId = checkInOperationId
        

        
    }

    public static func == (lhs: Variables, rhs: Variables) -> Bool {
      
        return lhs.waypointId == rhs.waypointId && 
              lhs.checkInOperationId == rhs.checkInOperationId
              
    }

    
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(waypointId)
  
  hasher.combine(checkInOperationId)
  
}

    enum CodingKeys: String, CodingKey {
      
      case waypointId
      
      case checkInOperationId
      
    }

    public func encode(to encoder: Encoder) throws {
      var container = encoder.container(keyedBy: CodingKeys.self)
      let codecHelper = CodecHelper<CodingKeys>()
      
      
      try codecHelper.encode(waypointId, forKey: .waypointId, container: &container)
      
      
      
      try codecHelper.encode(checkInOperationId, forKey: .checkInOperationId, container: &container)
      
      
    }

  }

  public struct Data: Decodable, Sendable {




public struct Query: Decodable, Sendable  {
  


public var 
waypoint: AnyValue?


  

  
  enum CodingKeys: String, CodingKey {
    
    case waypoint
    
  }

  public init(from decoder: any Decoder) throws {
    var container = try decoder.container(keyedBy: CodingKeys.self)
    let codecHelper = CodecHelper<CodingKeys>()

    
    
    self.waypoint = try codecHelper.decode(AnyValue?.self, forKey: .waypoint, container: &container)
    
    
  }
}
public var 
query: Query?



public var 
checkedIn: AnyValue?

  }

  public func ref(
        
waypointId: UUID
,
checkInOperationId: UUID

        ) -> MutationRef<CheckInWaypointMutation.Data,CheckInWaypointMutation.Variables>  {
        var variables = CheckInWaypointMutation.Variables(waypointId:waypointId,checkInOperationId:checkInOperationId)
        

        let ref = dataConnect.mutation(name: "CheckInWaypoint", variables: variables, resultsDataType:CheckInWaypointMutation.Data.self)
        return ref as MutationRef<CheckInWaypointMutation.Data,CheckInWaypointMutation.Variables>
   }

  @MainActor
   public func execute( 
        
waypointId: UUID
,
checkInOperationId: UUID

        ) async throws -> OperationResult<CheckInWaypointMutation.Data> {
        var variables = CheckInWaypointMutation.Variables(waypointId:waypointId,checkInOperationId:checkInOperationId)
        

        let ref = dataConnect.mutation(name: "CheckInWaypoint", variables: variables, resultsDataType:CheckInWaypointMutation.Data.self)
        
        return try await ref.execute()
        
   }
}






public class DeleteWaypointMutation{

  let dataConnect: DataConnect

  init(dataConnect: DataConnect) {
    self.dataConnect = dataConnect
  }

  public static let OperationName = "DeleteWaypoint"

  public typealias Ref = MutationRef<DeleteWaypointMutation.Data,DeleteWaypointMutation.Variables>

  public struct Variables: OperationVariable {
  
        
        public var
waypointId: UUID


    
    
    
    public init (
        
waypointId: UUID

        
        ) {
        self.waypointId = waypointId
        

        
    }

    public static func == (lhs: Variables, rhs: Variables) -> Bool {
      
        return lhs.waypointId == rhs.waypointId
              
    }

    
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(waypointId)
  
}

    enum CodingKeys: String, CodingKey {
      
      case waypointId
      
    }

    public func encode(to encoder: Encoder) throws {
      var container = encoder.container(keyedBy: CodingKeys.self)
      let codecHelper = CodecHelper<CodingKeys>()
      
      
      try codecHelper.encode(waypointId, forKey: .waypointId, container: &container)
      
      
    }

  }

  public struct Data: Decodable, Sendable {


public var 
deletedWaypoint: AnyValue?





public struct Query: Decodable, Sendable  {
  


public var 
waypoints: [AnyValue]?



public var 
pointLegs: [AnyValue]?


  

  
  enum CodingKeys: String, CodingKey {
    
    case waypoints
    
    case pointLegs
    
  }

  public init(from decoder: any Decoder) throws {
    var container = try decoder.container(keyedBy: CodingKeys.self)
    let codecHelper = CodecHelper<CodingKeys>()

    
    self.waypoints = try codecHelper.decode([AnyValue]?.self, forKey: .waypoints, container: &container)
    
    
    self.pointLegs = try codecHelper.decode([AnyValue]?.self, forKey: .pointLegs, container: &container)
    
    
  }
}
public var 
query: Query?

  }

  public func ref(
        
waypointId: UUID

        ) -> MutationRef<DeleteWaypointMutation.Data,DeleteWaypointMutation.Variables>  {
        var variables = DeleteWaypointMutation.Variables(waypointId:waypointId)
        

        let ref = dataConnect.mutation(name: "DeleteWaypoint", variables: variables, resultsDataType:DeleteWaypointMutation.Data.self)
        return ref as MutationRef<DeleteWaypointMutation.Data,DeleteWaypointMutation.Variables>
   }

  @MainActor
   public func execute( 
        
waypointId: UUID

        ) async throws -> OperationResult<DeleteWaypointMutation.Data> {
        var variables = DeleteWaypointMutation.Variables(waypointId:waypointId)
        

        let ref = dataConnect.mutation(name: "DeleteWaypoint", variables: variables, resultsDataType:DeleteWaypointMutation.Data.self)
        
        return try await ref.execute()
        
   }
}






public class ReorderWaypointsMutation{

  let dataConnect: DataConnect

  init(dataConnect: DataConnect) {
    self.dataConnect = dataConnect
  }

  public static let OperationName = "ReorderWaypoints"

  public typealias Ref = MutationRef<ReorderWaypointsMutation.Data,ReorderWaypointsMutation.Variables>

  public struct Variables: OperationVariable {
  
        
        public var
routeId: UUID

  
        
        public var
waypointIds: [UUID]


    
    
    
    public init (
        
routeId: UUID
,
        
waypointIds: [UUID]

        
        ) {
        self.routeId = routeId
        self.waypointIds = waypointIds
        

        
    }

    public static func == (lhs: Variables, rhs: Variables) -> Bool {
      
        return lhs.routeId == rhs.routeId && 
              lhs.waypointIds == rhs.waypointIds
              
    }

    
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(routeId)
  
  hasher.combine(waypointIds)
  
}

    enum CodingKeys: String, CodingKey {
      
      case routeId
      
      case waypointIds
      
    }

    public func encode(to encoder: Encoder) throws {
      var container = encoder.container(keyedBy: CodingKeys.self)
      let codecHelper = CodecHelper<CodingKeys>()
      
      
      try codecHelper.encode(routeId, forKey: .routeId, container: &container)
      
      
      
      try codecHelper.encode(waypointIds, forKey: .waypointIds, container: &container)
      
      
    }

  }

  public struct Data: Decodable, Sendable {




public struct Query: Decodable, Sendable  {
  


public var 
route: AnyValue?



public var 
waypoints: [AnyValue]?



public var 
pointLegs: [AnyValue]?


  

  
  enum CodingKeys: String, CodingKey {
    
    case route
    
    case waypoints
    
    case pointLegs
    
  }

  public init(from decoder: any Decoder) throws {
    var container = try decoder.container(keyedBy: CodingKeys.self)
    let codecHelper = CodecHelper<CodingKeys>()

    
    
    self.route = try codecHelper.decode(AnyValue?.self, forKey: .route, container: &container)
    
    
    self.waypoints = try codecHelper.decode([AnyValue]?.self, forKey: .waypoints, container: &container)
    
    
    self.pointLegs = try codecHelper.decode([AnyValue]?.self, forKey: .pointLegs, container: &container)
    
    
  }
}
public var 
query: Query?

  }

  public func ref(
        
routeId: UUID
,
waypointIds: [UUID]

        ) -> MutationRef<ReorderWaypointsMutation.Data,ReorderWaypointsMutation.Variables>  {
        var variables = ReorderWaypointsMutation.Variables(routeId:routeId,waypointIds:waypointIds)
        

        let ref = dataConnect.mutation(name: "ReorderWaypoints", variables: variables, resultsDataType:ReorderWaypointsMutation.Data.self)
        return ref as MutationRef<ReorderWaypointsMutation.Data,ReorderWaypointsMutation.Variables>
   }

  @MainActor
   public func execute( 
        
routeId: UUID
,
waypointIds: [UUID]

        ) async throws -> OperationResult<ReorderWaypointsMutation.Data> {
        var variables = ReorderWaypointsMutation.Variables(routeId:routeId,waypointIds:waypointIds)
        

        let ref = dataConnect.mutation(name: "ReorderWaypoints", variables: variables, resultsDataType:ReorderWaypointsMutation.Data.self)
        
        return try await ref.execute()
        
   }
}






public class UpdateWaypointMutation{

  let dataConnect: DataConnect

  init(dataConnect: DataConnect) {
    self.dataConnect = dataConnect
  }

  public static let OperationName = "UpdateWaypoint"

  public typealias Ref = MutationRef<UpdateWaypointMutation.Data,UpdateWaypointMutation.Variables>

  public struct Variables: OperationVariable {
  
        
        public var
id: UUID

  
        @OptionalVariable
        public var
displayName: String?

  
        @OptionalVariable
        public var
icon: String?

  
        @OptionalVariable
        public var
intro: String?

  
        @OptionalVariable
        public var
startTime: String?

  
        @OptionalVariable
        public var
endTime: String?

  
        @OptionalVariable
        public var
checkInRadius: Double?


    
    
    
    public init (
        
id: UUID

        
        
        ,
        _ optionalVars: ((inout Variables)->())? = nil
        ) {
        self.id = id
        

        
        if let optionalVars {
            optionalVars(&self)
        }
        
    }

    public static func == (lhs: Variables, rhs: Variables) -> Bool {
      
        return lhs.id == rhs.id && 
              lhs.displayName == rhs.displayName && 
              lhs.icon == rhs.icon && 
              lhs.intro == rhs.intro && 
              lhs.startTime == rhs.startTime && 
              lhs.endTime == rhs.endTime && 
              lhs.checkInRadius == rhs.checkInRadius
              
    }

    
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(id)
  
  hasher.combine(displayName)
  
  hasher.combine(icon)
  
  hasher.combine(intro)
  
  hasher.combine(startTime)
  
  hasher.combine(endTime)
  
  hasher.combine(checkInRadius)
  
}

    enum CodingKeys: String, CodingKey {
      
      case id
      
      case displayName
      
      case icon
      
      case intro
      
      case startTime
      
      case endTime
      
      case checkInRadius
      
    }

    public func encode(to encoder: Encoder) throws {
      var container = encoder.container(keyedBy: CodingKeys.self)
      let codecHelper = CodecHelper<CodingKeys>()
      
      
      try codecHelper.encode(id, forKey: .id, container: &container)
      
      
      if $displayName.isSet { 
      try codecHelper.encode(displayName, forKey: .displayName, container: &container)
      }
      
      if $icon.isSet { 
      try codecHelper.encode(icon, forKey: .icon, container: &container)
      }
      
      if $intro.isSet { 
      try codecHelper.encode(intro, forKey: .intro, container: &container)
      }
      
      if $startTime.isSet { 
      try codecHelper.encode(startTime, forKey: .startTime, container: &container)
      }
      
      if $endTime.isSet { 
      try codecHelper.encode(endTime, forKey: .endTime, container: &container)
      }
      
      if $checkInRadius.isSet { 
      try codecHelper.encode(checkInRadius, forKey: .checkInRadius, container: &container)
      }
      
    }

  }

  public struct Data: Decodable, Sendable {


public var 
waypoint: AnyValue?

  }

  public func ref(
        
id: UUID

        
        ,
        _ optionalVars: ((inout UpdateWaypointMutation.Variables)->())? = nil
        ) -> MutationRef<UpdateWaypointMutation.Data,UpdateWaypointMutation.Variables>  {
        var variables = UpdateWaypointMutation.Variables(id:id)
        
        if let optionalVars {
            optionalVars(&variables)
        }
        

        let ref = dataConnect.mutation(name: "UpdateWaypoint", variables: variables, resultsDataType:UpdateWaypointMutation.Data.self)
        return ref as MutationRef<UpdateWaypointMutation.Data,UpdateWaypointMutation.Variables>
   }

  @MainActor
   public func execute( 
        
id: UUID

        
        ,
        _ optionalVars: (@MainActor (inout UpdateWaypointMutation.Variables)->())? = nil
        ) async throws -> OperationResult<UpdateWaypointMutation.Data> {
        var variables = UpdateWaypointMutation.Variables(id:id)
        
        if let optionalVars {
            optionalVars(&variables)
        }
        

        let ref = dataConnect.mutation(name: "UpdateWaypoint", variables: variables, resultsDataType:UpdateWaypointMutation.Data.self)
        
        return try await ref.execute()
        
   }
}






public class UpdatePointLegMutation{

  let dataConnect: DataConnect

  init(dataConnect: DataConnect) {
    self.dataConnect = dataConnect
  }

  public static let OperationName = "UpdatePointLeg"

  public typealias Ref = MutationRef<UpdatePointLegMutation.Data,UpdatePointLegMutation.Variables>

  public struct Variables: OperationVariable {
  
        
        public var
pointLegId: UUID

  
        @OptionalVariable
        public var
transportType: TransportType?

  
        @OptionalVariable
        public var
expectedTravelTime: Int?

  
        @OptionalVariable
        public var
distance: Int?


    
    
    
    public init (
        
pointLegId: UUID

        
        
        ,
        _ optionalVars: ((inout Variables)->())? = nil
        ) {
        self.pointLegId = pointLegId
        

        
        if let optionalVars {
            optionalVars(&self)
        }
        
    }

    public static func == (lhs: Variables, rhs: Variables) -> Bool {
      
        return lhs.pointLegId == rhs.pointLegId && 
              lhs.transportType == rhs.transportType && 
              lhs.expectedTravelTime == rhs.expectedTravelTime && 
              lhs.distance == rhs.distance
              
    }

    
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(pointLegId)
  
  hasher.combine(transportType)
  
  hasher.combine(expectedTravelTime)
  
  hasher.combine(distance)
  
}

    enum CodingKeys: String, CodingKey {
      
      case pointLegId
      
      case transportType
      
      case expectedTravelTime
      
      case distance
      
    }

    public func encode(to encoder: Encoder) throws {
      var container = encoder.container(keyedBy: CodingKeys.self)
      let codecHelper = CodecHelper<CodingKeys>()
      
      
      try codecHelper.encode(pointLegId, forKey: .pointLegId, container: &container)
      
      
      if $transportType.isSet { 
      try codecHelper.encode(transportType, forKey: .transportType, container: &container)
      }
      
      if $expectedTravelTime.isSet { 
      try codecHelper.encode(expectedTravelTime, forKey: .expectedTravelTime, container: &container)
      }
      
      if $distance.isSet { 
      try codecHelper.encode(distance, forKey: .distance, container: &container)
      }
      
    }

  }

  public struct Data: Decodable, Sendable {


public var 
pointLeg: AnyValue?

  }

  public func ref(
        
pointLegId: UUID

        
        ,
        _ optionalVars: ((inout UpdatePointLegMutation.Variables)->())? = nil
        ) -> MutationRef<UpdatePointLegMutation.Data,UpdatePointLegMutation.Variables>  {
        var variables = UpdatePointLegMutation.Variables(pointLegId:pointLegId)
        
        if let optionalVars {
            optionalVars(&variables)
        }
        

        let ref = dataConnect.mutation(name: "UpdatePointLeg", variables: variables, resultsDataType:UpdatePointLegMutation.Data.self)
        return ref as MutationRef<UpdatePointLegMutation.Data,UpdatePointLegMutation.Variables>
   }

  @MainActor
   public func execute( 
        
pointLegId: UUID

        
        ,
        _ optionalVars: (@MainActor (inout UpdatePointLegMutation.Variables)->())? = nil
        ) async throws -> OperationResult<UpdatePointLegMutation.Data> {
        var variables = UpdatePointLegMutation.Variables(pointLegId:pointLegId)
        
        if let optionalVars {
            optionalVars(&variables)
        }
        

        let ref = dataConnect.mutation(name: "UpdatePointLeg", variables: variables, resultsDataType:UpdatePointLegMutation.Data.self)
        
        return try await ref.execute()
        
   }
}






public class CreateClueMutation{

  let dataConnect: DataConnect

  init(dataConnect: DataConnect) {
    self.dataConnect = dataConnect
  }

  public static let OperationName = "CreateClue"

  public typealias Ref = MutationRef<CreateClueMutation.Data,CreateClueMutation.Variables>

  public struct Variables: OperationVariable {
  
        
        public var
routeWaypointId: UUID

  
        
        public var
name: String

  
        
        public var
detail: String

  
        @OptionalVariable
        public var
brief: String?


    
    
    
    public init (
        
routeWaypointId: UUID
,
        
name: String
,
        
detail: String

        
        
        ,
        _ optionalVars: ((inout Variables)->())? = nil
        ) {
        self.routeWaypointId = routeWaypointId
        self.name = name
        self.detail = detail
        

        
        if let optionalVars {
            optionalVars(&self)
        }
        
    }

    public static func == (lhs: Variables, rhs: Variables) -> Bool {
      
        return lhs.routeWaypointId == rhs.routeWaypointId && 
              lhs.name == rhs.name && 
              lhs.detail == rhs.detail && 
              lhs.brief == rhs.brief
              
    }

    
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(routeWaypointId)
  
  hasher.combine(name)
  
  hasher.combine(detail)
  
  hasher.combine(brief)
  
}

    enum CodingKeys: String, CodingKey {
      
      case routeWaypointId
      
      case name
      
      case detail
      
      case brief
      
    }

    public func encode(to encoder: Encoder) throws {
      var container = encoder.container(keyedBy: CodingKeys.self)
      let codecHelper = CodecHelper<CodingKeys>()
      
      
      try codecHelper.encode(routeWaypointId, forKey: .routeWaypointId, container: &container)
      
      
      
      try codecHelper.encode(name, forKey: .name, container: &container)
      
      
      
      try codecHelper.encode(detail, forKey: .detail, container: &container)
      
      
      if $brief.isSet { 
      try codecHelper.encode(brief, forKey: .brief, container: &container)
      }
      
    }

  }

  public struct Data: Decodable, Sendable {


public var 
clue: AnyValue?

  }

  public func ref(
        
routeWaypointId: UUID
,
name: String
,
detail: String

        
        ,
        _ optionalVars: ((inout CreateClueMutation.Variables)->())? = nil
        ) -> MutationRef<CreateClueMutation.Data,CreateClueMutation.Variables>  {
        var variables = CreateClueMutation.Variables(routeWaypointId:routeWaypointId,name:name,detail:detail)
        
        if let optionalVars {
            optionalVars(&variables)
        }
        

        let ref = dataConnect.mutation(name: "CreateClue", variables: variables, resultsDataType:CreateClueMutation.Data.self)
        return ref as MutationRef<CreateClueMutation.Data,CreateClueMutation.Variables>
   }

  @MainActor
   public func execute( 
        
routeWaypointId: UUID
,
name: String
,
detail: String

        
        ,
        _ optionalVars: (@MainActor (inout CreateClueMutation.Variables)->())? = nil
        ) async throws -> OperationResult<CreateClueMutation.Data> {
        var variables = CreateClueMutation.Variables(routeWaypointId:routeWaypointId,name:name,detail:detail)
        
        if let optionalVars {
            optionalVars(&variables)
        }
        

        let ref = dataConnect.mutation(name: "CreateClue", variables: variables, resultsDataType:CreateClueMutation.Data.self)
        
        return try await ref.execute()
        
   }
}






public class CreateLocationConditionMutation{

  let dataConnect: DataConnect

  init(dataConnect: DataConnect) {
    self.dataConnect = dataConnect
  }

  public static let OperationName = "CreateLocationCondition"

  public typealias Ref = MutationRef<CreateLocationConditionMutation.Data,CreateLocationConditionMutation.Variables>

  public struct Variables: OperationVariable {
  
        
        public var
clueId: UUID

  
        
        public var
latitude: Double

  
        
        public var
longitude: Double


    
    
    
    public init (
        
clueId: UUID
,
        
latitude: Double
,
        
longitude: Double

        
        ) {
        self.clueId = clueId
        self.latitude = latitude
        self.longitude = longitude
        

        
    }

    public static func == (lhs: Variables, rhs: Variables) -> Bool {
      
        return lhs.clueId == rhs.clueId && 
              lhs.latitude == rhs.latitude && 
              lhs.longitude == rhs.longitude
              
    }

    
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(clueId)
  
  hasher.combine(latitude)
  
  hasher.combine(longitude)
  
}

    enum CodingKeys: String, CodingKey {
      
      case clueId
      
      case latitude
      
      case longitude
      
    }

    public func encode(to encoder: Encoder) throws {
      var container = encoder.container(keyedBy: CodingKeys.self)
      let codecHelper = CodecHelper<CodingKeys>()
      
      
      try codecHelper.encode(clueId, forKey: .clueId, container: &container)
      
      
      
      try codecHelper.encode(latitude, forKey: .latitude, container: &container)
      
      
      
      try codecHelper.encode(longitude, forKey: .longitude, container: &container)
      
      
    }

  }

  public struct Data: Decodable, Sendable {


public var 
locationCondition: AnyValue?

  }

  public func ref(
        
clueId: UUID
,
latitude: Double
,
longitude: Double

        ) -> MutationRef<CreateLocationConditionMutation.Data,CreateLocationConditionMutation.Variables>  {
        var variables = CreateLocationConditionMutation.Variables(clueId:clueId,latitude:latitude,longitude:longitude)
        

        let ref = dataConnect.mutation(name: "CreateLocationCondition", variables: variables, resultsDataType:CreateLocationConditionMutation.Data.self)
        return ref as MutationRef<CreateLocationConditionMutation.Data,CreateLocationConditionMutation.Variables>
   }

  @MainActor
   public func execute( 
        
clueId: UUID
,
latitude: Double
,
longitude: Double

        ) async throws -> OperationResult<CreateLocationConditionMutation.Data> {
        var variables = CreateLocationConditionMutation.Variables(clueId:clueId,latitude:latitude,longitude:longitude)
        

        let ref = dataConnect.mutation(name: "CreateLocationCondition", variables: variables, resultsDataType:CreateLocationConditionMutation.Data.self)
        
        return try await ref.execute()
        
   }
}






public class UpdateLocationConditionMutation{

  let dataConnect: DataConnect

  init(dataConnect: DataConnect) {
    self.dataConnect = dataConnect
  }

  public static let OperationName = "UpdateLocationCondition"

  public typealias Ref = MutationRef<UpdateLocationConditionMutation.Data,UpdateLocationConditionMutation.Variables>

  public struct Variables: OperationVariable {
  
        
        public var
conditionId: UUID

  
        @OptionalVariable
        public var
latitude: Double?

  
        @OptionalVariable
        public var
longitude: Double?

  
        @OptionalVariable
        public var
radius: Double?

  
        @OptionalVariable
        public var
guide: String?


    
    
    
    public init (
        
conditionId: UUID

        
        
        ,
        _ optionalVars: ((inout Variables)->())? = nil
        ) {
        self.conditionId = conditionId
        

        
        if let optionalVars {
            optionalVars(&self)
        }
        
    }

    public static func == (lhs: Variables, rhs: Variables) -> Bool {
      
        return lhs.conditionId == rhs.conditionId && 
              lhs.latitude == rhs.latitude && 
              lhs.longitude == rhs.longitude && 
              lhs.radius == rhs.radius && 
              lhs.guide == rhs.guide
              
    }

    
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(conditionId)
  
  hasher.combine(latitude)
  
  hasher.combine(longitude)
  
  hasher.combine(radius)
  
  hasher.combine(guide)
  
}

    enum CodingKeys: String, CodingKey {
      
      case conditionId
      
      case latitude
      
      case longitude
      
      case radius
      
      case guide
      
    }

    public func encode(to encoder: Encoder) throws {
      var container = encoder.container(keyedBy: CodingKeys.self)
      let codecHelper = CodecHelper<CodingKeys>()
      
      
      try codecHelper.encode(conditionId, forKey: .conditionId, container: &container)
      
      
      if $latitude.isSet { 
      try codecHelper.encode(latitude, forKey: .latitude, container: &container)
      }
      
      if $longitude.isSet { 
      try codecHelper.encode(longitude, forKey: .longitude, container: &container)
      }
      
      if $radius.isSet { 
      try codecHelper.encode(radius, forKey: .radius, container: &container)
      }
      
      if $guide.isSet { 
      try codecHelper.encode(guide, forKey: .guide, container: &container)
      }
      
    }

  }

  public struct Data: Decodable, Sendable {




public struct Query: Decodable, Sendable  {
  


public var 
locationCondition: AnyValue?


  

  
  enum CodingKeys: String, CodingKey {
    
    case locationCondition
    
  }

  public init(from decoder: any Decoder) throws {
    var container = try decoder.container(keyedBy: CodingKeys.self)
    let codecHelper = CodecHelper<CodingKeys>()

    
    
    self.locationCondition = try codecHelper.decode(AnyValue?.self, forKey: .locationCondition, container: &container)
    
    
  }
}
public var 
query: Query?

  }

  public func ref(
        
conditionId: UUID

        
        ,
        _ optionalVars: ((inout UpdateLocationConditionMutation.Variables)->())? = nil
        ) -> MutationRef<UpdateLocationConditionMutation.Data,UpdateLocationConditionMutation.Variables>  {
        var variables = UpdateLocationConditionMutation.Variables(conditionId:conditionId)
        
        if let optionalVars {
            optionalVars(&variables)
        }
        

        let ref = dataConnect.mutation(name: "UpdateLocationCondition", variables: variables, resultsDataType:UpdateLocationConditionMutation.Data.self)
        return ref as MutationRef<UpdateLocationConditionMutation.Data,UpdateLocationConditionMutation.Variables>
   }

  @MainActor
   public func execute( 
        
conditionId: UUID

        
        ,
        _ optionalVars: (@MainActor (inout UpdateLocationConditionMutation.Variables)->())? = nil
        ) async throws -> OperationResult<UpdateLocationConditionMutation.Data> {
        var variables = UpdateLocationConditionMutation.Variables(conditionId:conditionId)
        
        if let optionalVars {
            optionalVars(&variables)
        }
        

        let ref = dataConnect.mutation(name: "UpdateLocationCondition", variables: variables, resultsDataType:UpdateLocationConditionMutation.Data.self)
        
        return try await ref.execute()
        
   }
}






public class DeleteLocationConditionMutation{

  let dataConnect: DataConnect

  init(dataConnect: DataConnect) {
    self.dataConnect = dataConnect
  }

  public static let OperationName = "DeleteLocationCondition"

  public typealias Ref = MutationRef<DeleteLocationConditionMutation.Data,DeleteLocationConditionMutation.Variables>

  public struct Variables: OperationVariable {
  
        
        public var
conditionId: UUID


    
    
    
    public init (
        
conditionId: UUID

        
        ) {
        self.conditionId = conditionId
        

        
    }

    public static func == (lhs: Variables, rhs: Variables) -> Bool {
      
        return lhs.conditionId == rhs.conditionId
              
    }

    
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(conditionId)
  
}

    enum CodingKeys: String, CodingKey {
      
      case conditionId
      
    }

    public func encode(to encoder: Encoder) throws {
      var container = encoder.container(keyedBy: CodingKeys.self)
      let codecHelper = CodecHelper<CodingKeys>()
      
      
      try codecHelper.encode(conditionId, forKey: .conditionId, container: &container)
      
      
    }

  }

  public struct Data: Decodable, Sendable {


public var 
result: AnyValue?

  }

  public func ref(
        
conditionId: UUID

        ) -> MutationRef<DeleteLocationConditionMutation.Data,DeleteLocationConditionMutation.Variables>  {
        var variables = DeleteLocationConditionMutation.Variables(conditionId:conditionId)
        

        let ref = dataConnect.mutation(name: "DeleteLocationCondition", variables: variables, resultsDataType:DeleteLocationConditionMutation.Data.self)
        return ref as MutationRef<DeleteLocationConditionMutation.Data,DeleteLocationConditionMutation.Variables>
   }

  @MainActor
   public func execute( 
        
conditionId: UUID

        ) async throws -> OperationResult<DeleteLocationConditionMutation.Data> {
        var variables = DeleteLocationConditionMutation.Variables(conditionId:conditionId)
        

        let ref = dataConnect.mutation(name: "DeleteLocationCondition", variables: variables, resultsDataType:DeleteLocationConditionMutation.Data.self)
        
        return try await ref.execute()
        
   }
}






public class CompleteLocationConditionMutation{

  let dataConnect: DataConnect

  init(dataConnect: DataConnect) {
    self.dataConnect = dataConnect
  }

  public static let OperationName = "CompleteLocationCondition"

  public typealias Ref = MutationRef<CompleteLocationConditionMutation.Data,CompleteLocationConditionMutation.Variables>

  public struct Variables: OperationVariable {
  
        
        public var
conditionId: UUID


    
    
    
    public init (
        
conditionId: UUID

        
        ) {
        self.conditionId = conditionId
        

        
    }

    public static func == (lhs: Variables, rhs: Variables) -> Bool {
      
        return lhs.conditionId == rhs.conditionId
              
    }

    
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(conditionId)
  
}

    enum CodingKeys: String, CodingKey {
      
      case conditionId
      
    }

    public func encode(to encoder: Encoder) throws {
      var container = encoder.container(keyedBy: CodingKeys.self)
      let codecHelper = CodecHelper<CodingKeys>()
      
      
      try codecHelper.encode(conditionId, forKey: .conditionId, container: &container)
      
      
    }

  }

  public struct Data: Decodable, Sendable {


public var 
result: AnyValue?

  }

  public func ref(
        
conditionId: UUID

        ) -> MutationRef<CompleteLocationConditionMutation.Data,CompleteLocationConditionMutation.Variables>  {
        var variables = CompleteLocationConditionMutation.Variables(conditionId:conditionId)
        

        let ref = dataConnect.mutation(name: "CompleteLocationCondition", variables: variables, resultsDataType:CompleteLocationConditionMutation.Data.self)
        return ref as MutationRef<CompleteLocationConditionMutation.Data,CompleteLocationConditionMutation.Variables>
   }

  @MainActor
   public func execute( 
        
conditionId: UUID

        ) async throws -> OperationResult<CompleteLocationConditionMutation.Data> {
        var variables = CompleteLocationConditionMutation.Variables(conditionId:conditionId)
        

        let ref = dataConnect.mutation(name: "CompleteLocationCondition", variables: variables, resultsDataType:CompleteLocationConditionMutation.Data.self)
        
        return try await ref.execute()
        
   }
}






public class CompleteClueMutation{

  let dataConnect: DataConnect

  init(dataConnect: DataConnect) {
    self.dataConnect = dataConnect
  }

  public static let OperationName = "CompleteClue"

  public typealias Ref = MutationRef<CompleteClueMutation.Data,CompleteClueMutation.Variables>

  public struct Variables: OperationVariable {
  
        
        public var
clueId: UUID


    
    
    
    public init (
        
clueId: UUID

        
        ) {
        self.clueId = clueId
        

        
    }

    public static func == (lhs: Variables, rhs: Variables) -> Bool {
      
        return lhs.clueId == rhs.clueId
              
    }

    
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(clueId)
  
}

    enum CodingKeys: String, CodingKey {
      
      case clueId
      
    }

    public func encode(to encoder: Encoder) throws {
      var container = encoder.container(keyedBy: CodingKeys.self)
      let codecHelper = CodecHelper<CodingKeys>()
      
      
      try codecHelper.encode(clueId, forKey: .clueId, container: &container)
      
      
    }

  }

  public struct Data: Decodable, Sendable {


public var 
result: AnyValue?

  }

  public func ref(
        
clueId: UUID

        ) -> MutationRef<CompleteClueMutation.Data,CompleteClueMutation.Variables>  {
        var variables = CompleteClueMutation.Variables(clueId:clueId)
        

        let ref = dataConnect.mutation(name: "CompleteClue", variables: variables, resultsDataType:CompleteClueMutation.Data.self)
        return ref as MutationRef<CompleteClueMutation.Data,CompleteClueMutation.Variables>
   }

  @MainActor
   public func execute( 
        
clueId: UUID

        ) async throws -> OperationResult<CompleteClueMutation.Data> {
        var variables = CompleteClueMutation.Variables(clueId:clueId)
        

        let ref = dataConnect.mutation(name: "CompleteClue", variables: variables, resultsDataType:CompleteClueMutation.Data.self)
        
        return try await ref.execute()
        
   }
}






public class UpdateClueMutation{

  let dataConnect: DataConnect

  init(dataConnect: DataConnect) {
    self.dataConnect = dataConnect
  }

  public static let OperationName = "UpdateClue"

  public typealias Ref = MutationRef<UpdateClueMutation.Data,UpdateClueMutation.Variables>

  public struct Variables: OperationVariable {
  
        
        public var
clueId: UUID

  
        @OptionalVariable
        public var
name: String?

  
        @OptionalVariable
        public var
detail: String?

  
        @OptionalVariable
        public var
brief: String?


    
    
    
    public init (
        
clueId: UUID

        
        
        ,
        _ optionalVars: ((inout Variables)->())? = nil
        ) {
        self.clueId = clueId
        

        
        if let optionalVars {
            optionalVars(&self)
        }
        
    }

    public static func == (lhs: Variables, rhs: Variables) -> Bool {
      
        return lhs.clueId == rhs.clueId && 
              lhs.name == rhs.name && 
              lhs.detail == rhs.detail && 
              lhs.brief == rhs.brief
              
    }

    
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(clueId)
  
  hasher.combine(name)
  
  hasher.combine(detail)
  
  hasher.combine(brief)
  
}

    enum CodingKeys: String, CodingKey {
      
      case clueId
      
      case name
      
      case detail
      
      case brief
      
    }

    public func encode(to encoder: Encoder) throws {
      var container = encoder.container(keyedBy: CodingKeys.self)
      let codecHelper = CodecHelper<CodingKeys>()
      
      
      try codecHelper.encode(clueId, forKey: .clueId, container: &container)
      
      
      if $name.isSet { 
      try codecHelper.encode(name, forKey: .name, container: &container)
      }
      
      if $detail.isSet { 
      try codecHelper.encode(detail, forKey: .detail, container: &container)
      }
      
      if $brief.isSet { 
      try codecHelper.encode(brief, forKey: .brief, container: &container)
      }
      
    }

  }

  public struct Data: Decodable, Sendable {




public struct Query: Decodable, Sendable  {
  


public var 
clue: AnyValue?


  

  
  enum CodingKeys: String, CodingKey {
    
    case clue
    
  }

  public init(from decoder: any Decoder) throws {
    var container = try decoder.container(keyedBy: CodingKeys.self)
    let codecHelper = CodecHelper<CodingKeys>()

    
    
    self.clue = try codecHelper.decode(AnyValue?.self, forKey: .clue, container: &container)
    
    
  }
}
public var 
query: Query?

  }

  public func ref(
        
clueId: UUID

        
        ,
        _ optionalVars: ((inout UpdateClueMutation.Variables)->())? = nil
        ) -> MutationRef<UpdateClueMutation.Data,UpdateClueMutation.Variables>  {
        var variables = UpdateClueMutation.Variables(clueId:clueId)
        
        if let optionalVars {
            optionalVars(&variables)
        }
        

        let ref = dataConnect.mutation(name: "UpdateClue", variables: variables, resultsDataType:UpdateClueMutation.Data.self)
        return ref as MutationRef<UpdateClueMutation.Data,UpdateClueMutation.Variables>
   }

  @MainActor
   public func execute( 
        
clueId: UUID

        
        ,
        _ optionalVars: (@MainActor (inout UpdateClueMutation.Variables)->())? = nil
        ) async throws -> OperationResult<UpdateClueMutation.Data> {
        var variables = UpdateClueMutation.Variables(clueId:clueId)
        
        if let optionalVars {
            optionalVars(&variables)
        }
        

        let ref = dataConnect.mutation(name: "UpdateClue", variables: variables, resultsDataType:UpdateClueMutation.Data.self)
        
        return try await ref.execute()
        
   }
}






public class DeleteClueMutation{

  let dataConnect: DataConnect

  init(dataConnect: DataConnect) {
    self.dataConnect = dataConnect
  }

  public static let OperationName = "DeleteClue"

  public typealias Ref = MutationRef<DeleteClueMutation.Data,DeleteClueMutation.Variables>

  public struct Variables: OperationVariable {
  
        
        public var
clueId: UUID


    
    
    
    public init (
        
clueId: UUID

        
        ) {
        self.clueId = clueId
        

        
    }

    public static func == (lhs: Variables, rhs: Variables) -> Bool {
      
        return lhs.clueId == rhs.clueId
              
    }

    
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(clueId)
  
}

    enum CodingKeys: String, CodingKey {
      
      case clueId
      
    }

    public func encode(to encoder: Encoder) throws {
      var container = encoder.container(keyedBy: CodingKeys.self)
      let codecHelper = CodecHelper<CodingKeys>()
      
      
      try codecHelper.encode(clueId, forKey: .clueId, container: &container)
      
      
    }

  }

  public struct Data: Decodable, Sendable {


public var 
deleted: AnyValue?





public struct Query: Decodable, Sendable  {
  


public var 
remainingClues: [AnyValue]?


  

  
  enum CodingKeys: String, CodingKey {
    
    case remainingClues
    
  }

  public init(from decoder: any Decoder) throws {
    var container = try decoder.container(keyedBy: CodingKeys.self)
    let codecHelper = CodecHelper<CodingKeys>()

    
    self.remainingClues = try codecHelper.decode([AnyValue]?.self, forKey: .remainingClues, container: &container)
    
    
  }
}
public var 
query: Query?

  }

  public func ref(
        
clueId: UUID

        ) -> MutationRef<DeleteClueMutation.Data,DeleteClueMutation.Variables>  {
        var variables = DeleteClueMutation.Variables(clueId:clueId)
        

        let ref = dataConnect.mutation(name: "DeleteClue", variables: variables, resultsDataType:DeleteClueMutation.Data.self)
        return ref as MutationRef<DeleteClueMutation.Data,DeleteClueMutation.Variables>
   }

  @MainActor
   public func execute( 
        
clueId: UUID

        ) async throws -> OperationResult<DeleteClueMutation.Data> {
        var variables = DeleteClueMutation.Variables(clueId:clueId)
        

        let ref = dataConnect.mutation(name: "DeleteClue", variables: variables, resultsDataType:DeleteClueMutation.Data.self)
        
        return try await ref.execute()
        
   }
}






public class ReorderCluesMutation{

  let dataConnect: DataConnect

  init(dataConnect: DataConnect) {
    self.dataConnect = dataConnect
  }

  public static let OperationName = "ReorderClues"

  public typealias Ref = MutationRef<ReorderCluesMutation.Data,ReorderCluesMutation.Variables>

  public struct Variables: OperationVariable {
  
        
        public var
routeWaypointId: UUID

  
        
        public var
clueIds: [UUID]


    
    
    
    public init (
        
routeWaypointId: UUID
,
        
clueIds: [UUID]

        
        ) {
        self.routeWaypointId = routeWaypointId
        self.clueIds = clueIds
        

        
    }

    public static func == (lhs: Variables, rhs: Variables) -> Bool {
      
        return lhs.routeWaypointId == rhs.routeWaypointId && 
              lhs.clueIds == rhs.clueIds
              
    }

    
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(routeWaypointId)
  
  hasher.combine(clueIds)
  
}

    enum CodingKeys: String, CodingKey {
      
      case routeWaypointId
      
      case clueIds
      
    }

    public func encode(to encoder: Encoder) throws {
      var container = encoder.container(keyedBy: CodingKeys.self)
      let codecHelper = CodecHelper<CodingKeys>()
      
      
      try codecHelper.encode(routeWaypointId, forKey: .routeWaypointId, container: &container)
      
      
      
      try codecHelper.encode(clueIds, forKey: .clueIds, container: &container)
      
      
    }

  }

  public struct Data: Decodable, Sendable {




public struct Query: Decodable, Sendable  {
  


public var 
clues: [AnyValue]?


  

  
  enum CodingKeys: String, CodingKey {
    
    case clues
    
  }

  public init(from decoder: any Decoder) throws {
    var container = try decoder.container(keyedBy: CodingKeys.self)
    let codecHelper = CodecHelper<CodingKeys>()

    
    self.clues = try codecHelper.decode([AnyValue]?.self, forKey: .clues, container: &container)
    
    
  }
}
public var 
query: Query?

  }

  public func ref(
        
routeWaypointId: UUID
,
clueIds: [UUID]

        ) -> MutationRef<ReorderCluesMutation.Data,ReorderCluesMutation.Variables>  {
        var variables = ReorderCluesMutation.Variables(routeWaypointId:routeWaypointId,clueIds:clueIds)
        

        let ref = dataConnect.mutation(name: "ReorderClues", variables: variables, resultsDataType:ReorderCluesMutation.Data.self)
        return ref as MutationRef<ReorderCluesMutation.Data,ReorderCluesMutation.Variables>
   }

  @MainActor
   public func execute( 
        
routeWaypointId: UUID
,
clueIds: [UUID]

        ) async throws -> OperationResult<ReorderCluesMutation.Data> {
        var variables = ReorderCluesMutation.Variables(routeWaypointId:routeWaypointId,clueIds:clueIds)
        

        let ref = dataConnect.mutation(name: "ReorderClues", variables: variables, resultsDataType:ReorderCluesMutation.Data.self)
        
        return try await ref.execute()
        
   }
}






public class CreateNoteMutation{

  let dataConnect: DataConnect

  init(dataConnect: DataConnect) {
    self.dataConnect = dataConnect
  }

  public static let OperationName = "CreateNote"

  public typealias Ref = MutationRef<CreateNoteMutation.Data,CreateNoteMutation.Variables>

  public struct Variables: OperationVariable {
  
        
        public var
adventureId: UUID

  
        
        public var
icon: String

  
        
        public var
body: String


    
    
    
    public init (
        
adventureId: UUID
,
        
icon: String
,
        
body: String

        
        ) {
        self.adventureId = adventureId
        self.icon = icon
        self.body = body
        

        
    }

    public static func == (lhs: Variables, rhs: Variables) -> Bool {
      
        return lhs.adventureId == rhs.adventureId && 
              lhs.icon == rhs.icon && 
              lhs.body == rhs.body
              
    }

    
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(adventureId)
  
  hasher.combine(icon)
  
  hasher.combine(body)
  
}

    enum CodingKeys: String, CodingKey {
      
      case adventureId
      
      case icon
      
      case body
      
    }

    public func encode(to encoder: Encoder) throws {
      var container = encoder.container(keyedBy: CodingKeys.self)
      let codecHelper = CodecHelper<CodingKeys>()
      
      
      try codecHelper.encode(adventureId, forKey: .adventureId, container: &container)
      
      
      
      try codecHelper.encode(icon, forKey: .icon, container: &container)
      
      
      
      try codecHelper.encode(body, forKey: .body, container: &container)
      
      
    }

  }

  public struct Data: Decodable, Sendable {


public var 
note: AnyValue?

  }

  public func ref(
        
adventureId: UUID
,
icon: String
,
body: String

        ) -> MutationRef<CreateNoteMutation.Data,CreateNoteMutation.Variables>  {
        var variables = CreateNoteMutation.Variables(adventureId:adventureId,icon:icon,body:body)
        

        let ref = dataConnect.mutation(name: "CreateNote", variables: variables, resultsDataType:CreateNoteMutation.Data.self)
        return ref as MutationRef<CreateNoteMutation.Data,CreateNoteMutation.Variables>
   }

  @MainActor
   public func execute( 
        
adventureId: UUID
,
icon: String
,
body: String

        ) async throws -> OperationResult<CreateNoteMutation.Data> {
        var variables = CreateNoteMutation.Variables(adventureId:adventureId,icon:icon,body:body)
        

        let ref = dataConnect.mutation(name: "CreateNote", variables: variables, resultsDataType:CreateNoteMutation.Data.self)
        
        return try await ref.execute()
        
   }
}






public class UpdateNoteMutation{

  let dataConnect: DataConnect

  init(dataConnect: DataConnect) {
    self.dataConnect = dataConnect
  }

  public static let OperationName = "UpdateNote"

  public typealias Ref = MutationRef<UpdateNoteMutation.Data,UpdateNoteMutation.Variables>

  public struct Variables: OperationVariable {
  
        
        public var
noteId: UUID

  
        @OptionalVariable
        public var
icon: String?

  
        @OptionalVariable
        public var
body: String?


    
    
    
    public init (
        
noteId: UUID

        
        
        ,
        _ optionalVars: ((inout Variables)->())? = nil
        ) {
        self.noteId = noteId
        

        
        if let optionalVars {
            optionalVars(&self)
        }
        
    }

    public static func == (lhs: Variables, rhs: Variables) -> Bool {
      
        return lhs.noteId == rhs.noteId && 
              lhs.icon == rhs.icon && 
              lhs.body == rhs.body
              
    }

    
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(noteId)
  
  hasher.combine(icon)
  
  hasher.combine(body)
  
}

    enum CodingKeys: String, CodingKey {
      
      case noteId
      
      case icon
      
      case body
      
    }

    public func encode(to encoder: Encoder) throws {
      var container = encoder.container(keyedBy: CodingKeys.self)
      let codecHelper = CodecHelper<CodingKeys>()
      
      
      try codecHelper.encode(noteId, forKey: .noteId, container: &container)
      
      
      if $icon.isSet { 
      try codecHelper.encode(icon, forKey: .icon, container: &container)
      }
      
      if $body.isSet { 
      try codecHelper.encode(body, forKey: .body, container: &container)
      }
      
    }

  }

  public struct Data: Decodable, Sendable {




public struct Query: Decodable, Sendable  {
  


public var 
note: AnyValue?


  

  
  enum CodingKeys: String, CodingKey {
    
    case note
    
  }

  public init(from decoder: any Decoder) throws {
    var container = try decoder.container(keyedBy: CodingKeys.self)
    let codecHelper = CodecHelper<CodingKeys>()

    
    
    self.note = try codecHelper.decode(AnyValue?.self, forKey: .note, container: &container)
    
    
  }
}
public var 
query: Query?

  }

  public func ref(
        
noteId: UUID

        
        ,
        _ optionalVars: ((inout UpdateNoteMutation.Variables)->())? = nil
        ) -> MutationRef<UpdateNoteMutation.Data,UpdateNoteMutation.Variables>  {
        var variables = UpdateNoteMutation.Variables(noteId:noteId)
        
        if let optionalVars {
            optionalVars(&variables)
        }
        

        let ref = dataConnect.mutation(name: "UpdateNote", variables: variables, resultsDataType:UpdateNoteMutation.Data.self)
        return ref as MutationRef<UpdateNoteMutation.Data,UpdateNoteMutation.Variables>
   }

  @MainActor
   public func execute( 
        
noteId: UUID

        
        ,
        _ optionalVars: (@MainActor (inout UpdateNoteMutation.Variables)->())? = nil
        ) async throws -> OperationResult<UpdateNoteMutation.Data> {
        var variables = UpdateNoteMutation.Variables(noteId:noteId)
        
        if let optionalVars {
            optionalVars(&variables)
        }
        

        let ref = dataConnect.mutation(name: "UpdateNote", variables: variables, resultsDataType:UpdateNoteMutation.Data.self)
        
        return try await ref.execute()
        
   }
}






public class DeleteNoteMutation{

  let dataConnect: DataConnect

  init(dataConnect: DataConnect) {
    self.dataConnect = dataConnect
  }

  public static let OperationName = "DeleteNote"

  public typealias Ref = MutationRef<DeleteNoteMutation.Data,DeleteNoteMutation.Variables>

  public struct Variables: OperationVariable {
  
        
        public var
noteId: UUID


    
    
    
    public init (
        
noteId: UUID

        
        ) {
        self.noteId = noteId
        

        
    }

    public static func == (lhs: Variables, rhs: Variables) -> Bool {
      
        return lhs.noteId == rhs.noteId
              
    }

    
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(noteId)
  
}

    enum CodingKeys: String, CodingKey {
      
      case noteId
      
    }

    public func encode(to encoder: Encoder) throws {
      var container = encoder.container(keyedBy: CodingKeys.self)
      let codecHelper = CodecHelper<CodingKeys>()
      
      
      try codecHelper.encode(noteId, forKey: .noteId, container: &container)
      
      
    }

  }

  public struct Data: Decodable, Sendable {


public var 
deleted: AnyValue?





public struct Query: Decodable, Sendable  {
  


public var 
notes: [AnyValue]?


  

  
  enum CodingKeys: String, CodingKey {
    
    case notes
    
  }

  public init(from decoder: any Decoder) throws {
    var container = try decoder.container(keyedBy: CodingKeys.self)
    let codecHelper = CodecHelper<CodingKeys>()

    
    self.notes = try codecHelper.decode([AnyValue]?.self, forKey: .notes, container: &container)
    
    
  }
}
public var 
query: Query?

  }

  public func ref(
        
noteId: UUID

        ) -> MutationRef<DeleteNoteMutation.Data,DeleteNoteMutation.Variables>  {
        var variables = DeleteNoteMutation.Variables(noteId:noteId)
        

        let ref = dataConnect.mutation(name: "DeleteNote", variables: variables, resultsDataType:DeleteNoteMutation.Data.self)
        return ref as MutationRef<DeleteNoteMutation.Data,DeleteNoteMutation.Variables>
   }

  @MainActor
   public func execute( 
        
noteId: UUID

        ) async throws -> OperationResult<DeleteNoteMutation.Data> {
        var variables = DeleteNoteMutation.Variables(noteId:noteId)
        

        let ref = dataConnect.mutation(name: "DeleteNote", variables: variables, resultsDataType:DeleteNoteMutation.Data.self)
        
        return try await ref.execute()
        
   }
}






public class ReorderNotesMutation{

  let dataConnect: DataConnect

  init(dataConnect: DataConnect) {
    self.dataConnect = dataConnect
  }

  public static let OperationName = "ReorderNotes"

  public typealias Ref = MutationRef<ReorderNotesMutation.Data,ReorderNotesMutation.Variables>

  public struct Variables: OperationVariable {
  
        
        public var
adventureId: UUID

  
        
        public var
noteIds: [UUID]


    
    
    
    public init (
        
adventureId: UUID
,
        
noteIds: [UUID]

        
        ) {
        self.adventureId = adventureId
        self.noteIds = noteIds
        

        
    }

    public static func == (lhs: Variables, rhs: Variables) -> Bool {
      
        return lhs.adventureId == rhs.adventureId && 
              lhs.noteIds == rhs.noteIds
              
    }

    
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(adventureId)
  
  hasher.combine(noteIds)
  
}

    enum CodingKeys: String, CodingKey {
      
      case adventureId
      
      case noteIds
      
    }

    public func encode(to encoder: Encoder) throws {
      var container = encoder.container(keyedBy: CodingKeys.self)
      let codecHelper = CodecHelper<CodingKeys>()
      
      
      try codecHelper.encode(adventureId, forKey: .adventureId, container: &container)
      
      
      
      try codecHelper.encode(noteIds, forKey: .noteIds, container: &container)
      
      
    }

  }

  public struct Data: Decodable, Sendable {




public struct Query: Decodable, Sendable  {
  


public var 
notes: [AnyValue]?


  

  
  enum CodingKeys: String, CodingKey {
    
    case notes
    
  }

  public init(from decoder: any Decoder) throws {
    var container = try decoder.container(keyedBy: CodingKeys.self)
    let codecHelper = CodecHelper<CodingKeys>()

    
    self.notes = try codecHelper.decode([AnyValue]?.self, forKey: .notes, container: &container)
    
    
  }
}
public var 
query: Query?

  }

  public func ref(
        
adventureId: UUID
,
noteIds: [UUID]

        ) -> MutationRef<ReorderNotesMutation.Data,ReorderNotesMutation.Variables>  {
        var variables = ReorderNotesMutation.Variables(adventureId:adventureId,noteIds:noteIds)
        

        let ref = dataConnect.mutation(name: "ReorderNotes", variables: variables, resultsDataType:ReorderNotesMutation.Data.self)
        return ref as MutationRef<ReorderNotesMutation.Data,ReorderNotesMutation.Variables>
   }

  @MainActor
   public func execute( 
        
adventureId: UUID
,
noteIds: [UUID]

        ) async throws -> OperationResult<ReorderNotesMutation.Data> {
        var variables = ReorderNotesMutation.Variables(adventureId:adventureId,noteIds:noteIds)
        

        let ref = dataConnect.mutation(name: "ReorderNotes", variables: variables, resultsDataType:ReorderNotesMutation.Data.self)
        
        return try await ref.execute()
        
   }
}






public class CreateRouteMutation{

  let dataConnect: DataConnect

  init(dataConnect: DataConnect) {
    self.dataConnect = dataConnect
  }

  public static let OperationName = "CreateRoute"

  public typealias Ref = MutationRef<CreateRouteMutation.Data,CreateRouteMutation.Variables>

  public struct Variables: OperationVariable {
  
        
        public var
adventureId: UUID

  
        
        public var
name: String

  
        @OptionalVariable
        public var
brief: String?

  
        @OptionalVariable
        public var
intro: String?

  
        
        public var
day: Int

  
        @OptionalVariable
        public var
defaultTransportType: TransportType?


    
    
    
    public init (
        
adventureId: UUID
,
        
name: String
,
        
day: Int

        
        
        ,
        _ optionalVars: ((inout Variables)->())? = nil
        ) {
        self.adventureId = adventureId
        self.name = name
        self.day = day
        

        
        if let optionalVars {
            optionalVars(&self)
        }
        
    }

    public static func == (lhs: Variables, rhs: Variables) -> Bool {
      
        return lhs.adventureId == rhs.adventureId && 
              lhs.name == rhs.name && 
              lhs.brief == rhs.brief && 
              lhs.intro == rhs.intro && 
              lhs.day == rhs.day && 
              lhs.defaultTransportType == rhs.defaultTransportType
              
    }

    
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(adventureId)
  
  hasher.combine(name)
  
  hasher.combine(brief)
  
  hasher.combine(intro)
  
  hasher.combine(day)
  
  hasher.combine(defaultTransportType)
  
}

    enum CodingKeys: String, CodingKey {
      
      case adventureId
      
      case name
      
      case brief
      
      case intro
      
      case day
      
      case defaultTransportType
      
    }

    public func encode(to encoder: Encoder) throws {
      var container = encoder.container(keyedBy: CodingKeys.self)
      let codecHelper = CodecHelper<CodingKeys>()
      
      
      try codecHelper.encode(adventureId, forKey: .adventureId, container: &container)
      
      
      
      try codecHelper.encode(name, forKey: .name, container: &container)
      
      
      if $brief.isSet { 
      try codecHelper.encode(brief, forKey: .brief, container: &container)
      }
      
      if $intro.isSet { 
      try codecHelper.encode(intro, forKey: .intro, container: &container)
      }
      
      
      try codecHelper.encode(day, forKey: .day, container: &container)
      
      
      if $defaultTransportType.isSet { 
      try codecHelper.encode(defaultTransportType, forKey: .defaultTransportType, container: &container)
      }
      
    }

  }

  public struct Data: Decodable, Sendable {


public var 
route: AnyValue?

  }

  public func ref(
        
adventureId: UUID
,
name: String
,
day: Int

        
        ,
        _ optionalVars: ((inout CreateRouteMutation.Variables)->())? = nil
        ) -> MutationRef<CreateRouteMutation.Data,CreateRouteMutation.Variables>  {
        var variables = CreateRouteMutation.Variables(adventureId:adventureId,name:name,day:day)
        
        if let optionalVars {
            optionalVars(&variables)
        }
        

        let ref = dataConnect.mutation(name: "CreateRoute", variables: variables, resultsDataType:CreateRouteMutation.Data.self)
        return ref as MutationRef<CreateRouteMutation.Data,CreateRouteMutation.Variables>
   }

  @MainActor
   public func execute( 
        
adventureId: UUID
,
name: String
,
day: Int

        
        ,
        _ optionalVars: (@MainActor (inout CreateRouteMutation.Variables)->())? = nil
        ) async throws -> OperationResult<CreateRouteMutation.Data> {
        var variables = CreateRouteMutation.Variables(adventureId:adventureId,name:name,day:day)
        
        if let optionalVars {
            optionalVars(&variables)
        }
        

        let ref = dataConnect.mutation(name: "CreateRoute", variables: variables, resultsDataType:CreateRouteMutation.Data.self)
        
        return try await ref.execute()
        
   }
}






public class UpdateRouteMutation{

  let dataConnect: DataConnect

  init(dataConnect: DataConnect) {
    self.dataConnect = dataConnect
  }

  public static let OperationName = "UpdateRoute"

  public typealias Ref = MutationRef<UpdateRouteMutation.Data,UpdateRouteMutation.Variables>

  public struct Variables: OperationVariable {
  
        
        public var
adventureId: UUID

  
        
        public var
id: UUID

  
        @OptionalVariable
        public var
name: String?

  
        @OptionalVariable
        public var
brief: String?

  
        @OptionalVariable
        public var
intro: String?

  
        @OptionalVariable
        public var
defaultTransportType: TransportType?


    
    
    
    public init (
        
adventureId: UUID
,
        
id: UUID

        
        
        ,
        _ optionalVars: ((inout Variables)->())? = nil
        ) {
        self.adventureId = adventureId
        self.id = id
        

        
        if let optionalVars {
            optionalVars(&self)
        }
        
    }

    public static func == (lhs: Variables, rhs: Variables) -> Bool {
      
        return lhs.adventureId == rhs.adventureId && 
              lhs.id == rhs.id && 
              lhs.name == rhs.name && 
              lhs.brief == rhs.brief && 
              lhs.intro == rhs.intro && 
              lhs.defaultTransportType == rhs.defaultTransportType
              
    }

    
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(adventureId)
  
  hasher.combine(id)
  
  hasher.combine(name)
  
  hasher.combine(brief)
  
  hasher.combine(intro)
  
  hasher.combine(defaultTransportType)
  
}

    enum CodingKeys: String, CodingKey {
      
      case adventureId
      
      case id
      
      case name
      
      case brief
      
      case intro
      
      case defaultTransportType
      
    }

    public func encode(to encoder: Encoder) throws {
      var container = encoder.container(keyedBy: CodingKeys.self)
      let codecHelper = CodecHelper<CodingKeys>()
      
      
      try codecHelper.encode(adventureId, forKey: .adventureId, container: &container)
      
      
      
      try codecHelper.encode(id, forKey: .id, container: &container)
      
      
      if $name.isSet { 
      try codecHelper.encode(name, forKey: .name, container: &container)
      }
      
      if $brief.isSet { 
      try codecHelper.encode(brief, forKey: .brief, container: &container)
      }
      
      if $intro.isSet { 
      try codecHelper.encode(intro, forKey: .intro, container: &container)
      }
      
      if $defaultTransportType.isSet { 
      try codecHelper.encode(defaultTransportType, forKey: .defaultTransportType, container: &container)
      }
      
    }

  }

  public struct Data: Decodable, Sendable {


public var 
route: AnyValue?

  }

  public func ref(
        
adventureId: UUID
,
id: UUID

        
        ,
        _ optionalVars: ((inout UpdateRouteMutation.Variables)->())? = nil
        ) -> MutationRef<UpdateRouteMutation.Data,UpdateRouteMutation.Variables>  {
        var variables = UpdateRouteMutation.Variables(adventureId:adventureId,id:id)
        
        if let optionalVars {
            optionalVars(&variables)
        }
        

        let ref = dataConnect.mutation(name: "UpdateRoute", variables: variables, resultsDataType:UpdateRouteMutation.Data.self)
        return ref as MutationRef<UpdateRouteMutation.Data,UpdateRouteMutation.Variables>
   }

  @MainActor
   public func execute( 
        
adventureId: UUID
,
id: UUID

        
        ,
        _ optionalVars: (@MainActor (inout UpdateRouteMutation.Variables)->())? = nil
        ) async throws -> OperationResult<UpdateRouteMutation.Data> {
        var variables = UpdateRouteMutation.Variables(adventureId:adventureId,id:id)
        
        if let optionalVars {
            optionalVars(&variables)
        }
        

        let ref = dataConnect.mutation(name: "UpdateRoute", variables: variables, resultsDataType:UpdateRouteMutation.Data.self)
        
        return try await ref.execute()
        
   }
}






public class DeleteRouteMutation{

  let dataConnect: DataConnect

  init(dataConnect: DataConnect) {
    self.dataConnect = dataConnect
  }

  public static let OperationName = "DeleteRoute"

  public typealias Ref = MutationRef<DeleteRouteMutation.Data,DeleteRouteMutation.Variables>

  public struct Variables: OperationVariable {
  
        
        public var
adventureId: UUID

  
        
        public var
id: UUID


    
    
    
    public init (
        
adventureId: UUID
,
        
id: UUID

        
        ) {
        self.adventureId = adventureId
        self.id = id
        

        
    }

    public static func == (lhs: Variables, rhs: Variables) -> Bool {
      
        return lhs.adventureId == rhs.adventureId && 
              lhs.id == rhs.id
              
    }

    
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(adventureId)
  
  hasher.combine(id)
  
}

    enum CodingKeys: String, CodingKey {
      
      case adventureId
      
      case id
      
    }

    public func encode(to encoder: Encoder) throws {
      var container = encoder.container(keyedBy: CodingKeys.self)
      let codecHelper = CodecHelper<CodingKeys>()
      
      
      try codecHelper.encode(adventureId, forKey: .adventureId, container: &container)
      
      
      
      try codecHelper.encode(id, forKey: .id, container: &container)
      
      
    }

  }

  public struct Data: Decodable, Sendable {


public var 
route: AnyValue?

  }

  public func ref(
        
adventureId: UUID
,
id: UUID

        ) -> MutationRef<DeleteRouteMutation.Data,DeleteRouteMutation.Variables>  {
        var variables = DeleteRouteMutation.Variables(adventureId:adventureId,id:id)
        

        let ref = dataConnect.mutation(name: "DeleteRoute", variables: variables, resultsDataType:DeleteRouteMutation.Data.self)
        return ref as MutationRef<DeleteRouteMutation.Data,DeleteRouteMutation.Variables>
   }

  @MainActor
   public func execute( 
        
adventureId: UUID
,
id: UUID

        ) async throws -> OperationResult<DeleteRouteMutation.Data> {
        var variables = DeleteRouteMutation.Variables(adventureId:adventureId,id:id)
        

        let ref = dataConnect.mutation(name: "DeleteRoute", variables: variables, resultsDataType:DeleteRouteMutation.Data.self)
        
        return try await ref.execute()
        
   }
}






public class ReorderRoutesMutation{

  let dataConnect: DataConnect

  init(dataConnect: DataConnect) {
    self.dataConnect = dataConnect
  }

  public static let OperationName = "ReorderRoutes"

  public typealias Ref = MutationRef<ReorderRoutesMutation.Data,ReorderRoutesMutation.Variables>

  public struct Variables: OperationVariable {
  
        
        public var
adventureId: UUID

  
        
        public var
routes: AnyValue


    
    
    
    public init (
        
adventureId: UUID
,
        
routes: AnyValue

        
        ) {
        self.adventureId = adventureId
        self.routes = routes
        

        
    }

    public static func == (lhs: Variables, rhs: Variables) -> Bool {
      
        return lhs.adventureId == rhs.adventureId && 
              lhs.routes == rhs.routes
              
    }

    
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(adventureId)
  
  hasher.combine(routes)
  
}

    enum CodingKeys: String, CodingKey {
      
      case adventureId
      
      case routes
      
    }

    public func encode(to encoder: Encoder) throws {
      var container = encoder.container(keyedBy: CodingKeys.self)
      let codecHelper = CodecHelper<CodingKeys>()
      
      
      try codecHelper.encode(adventureId, forKey: .adventureId, container: &container)
      
      
      
      try codecHelper.encode(routes, forKey: .routes, container: &container)
      
      
    }

  }

  public struct Data: Decodable, Sendable {


public var 
result: AnyValue?

  }

  public func ref(
        
adventureId: UUID
,
routes: AnyValue

        ) -> MutationRef<ReorderRoutesMutation.Data,ReorderRoutesMutation.Variables>  {
        var variables = ReorderRoutesMutation.Variables(adventureId:adventureId,routes:routes)
        

        let ref = dataConnect.mutation(name: "ReorderRoutes", variables: variables, resultsDataType:ReorderRoutesMutation.Data.self)
        return ref as MutationRef<ReorderRoutesMutation.Data,ReorderRoutesMutation.Variables>
   }

  @MainActor
   public func execute( 
        
adventureId: UUID
,
routes: AnyValue

        ) async throws -> OperationResult<ReorderRoutesMutation.Data> {
        var variables = ReorderRoutesMutation.Variables(adventureId:adventureId,routes:routes)
        

        let ref = dataConnect.mutation(name: "ReorderRoutes", variables: variables, resultsDataType:ReorderRoutesMutation.Data.self)
        
        return try await ref.execute()
        
   }
}






public class CreatePhotoConditionMutation{

  let dataConnect: DataConnect

  init(dataConnect: DataConnect) {
    self.dataConnect = dataConnect
  }

  public static let OperationName = "CreatePhotoCondition"

  public typealias Ref = MutationRef<CreatePhotoConditionMutation.Data,CreatePhotoConditionMutation.Variables>

  public struct Variables: OperationVariable {
  
        
        public var
clueId: UUID

  
        
        public var
name: String

  
        
        public var
referenceImagePath: String

  
        @OptionalVariable
        public var
threshold: Double?


    
    
    
    public init (
        
clueId: UUID
,
        
name: String
,
        
referenceImagePath: String

        
        
        ,
        _ optionalVars: ((inout Variables)->())? = nil
        ) {
        self.clueId = clueId
        self.name = name
        self.referenceImagePath = referenceImagePath
        

        
        if let optionalVars {
            optionalVars(&self)
        }
        
    }

    public static func == (lhs: Variables, rhs: Variables) -> Bool {
      
        return lhs.clueId == rhs.clueId && 
              lhs.name == rhs.name && 
              lhs.referenceImagePath == rhs.referenceImagePath && 
              lhs.threshold == rhs.threshold
              
    }

    
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(clueId)
  
  hasher.combine(name)
  
  hasher.combine(referenceImagePath)
  
  hasher.combine(threshold)
  
}

    enum CodingKeys: String, CodingKey {
      
      case clueId
      
      case name
      
      case referenceImagePath
      
      case threshold
      
    }

    public func encode(to encoder: Encoder) throws {
      var container = encoder.container(keyedBy: CodingKeys.self)
      let codecHelper = CodecHelper<CodingKeys>()
      
      
      try codecHelper.encode(clueId, forKey: .clueId, container: &container)
      
      
      
      try codecHelper.encode(name, forKey: .name, container: &container)
      
      
      
      try codecHelper.encode(referenceImagePath, forKey: .referenceImagePath, container: &container)
      
      
      if $threshold.isSet { 
      try codecHelper.encode(threshold, forKey: .threshold, container: &container)
      }
      
    }

  }

  public struct Data: Decodable, Sendable {


public var 
photoCondition: AnyValue?

  }

  public func ref(
        
clueId: UUID
,
name: String
,
referenceImagePath: String

        
        ,
        _ optionalVars: ((inout CreatePhotoConditionMutation.Variables)->())? = nil
        ) -> MutationRef<CreatePhotoConditionMutation.Data,CreatePhotoConditionMutation.Variables>  {
        var variables = CreatePhotoConditionMutation.Variables(clueId:clueId,name:name,referenceImagePath:referenceImagePath)
        
        if let optionalVars {
            optionalVars(&variables)
        }
        

        let ref = dataConnect.mutation(name: "CreatePhotoCondition", variables: variables, resultsDataType:CreatePhotoConditionMutation.Data.self)
        return ref as MutationRef<CreatePhotoConditionMutation.Data,CreatePhotoConditionMutation.Variables>
   }

  @MainActor
   public func execute( 
        
clueId: UUID
,
name: String
,
referenceImagePath: String

        
        ,
        _ optionalVars: (@MainActor (inout CreatePhotoConditionMutation.Variables)->())? = nil
        ) async throws -> OperationResult<CreatePhotoConditionMutation.Data> {
        var variables = CreatePhotoConditionMutation.Variables(clueId:clueId,name:name,referenceImagePath:referenceImagePath)
        
        if let optionalVars {
            optionalVars(&variables)
        }
        

        let ref = dataConnect.mutation(name: "CreatePhotoCondition", variables: variables, resultsDataType:CreatePhotoConditionMutation.Data.self)
        
        return try await ref.execute()
        
   }
}






public class UpdatePhotoConditionMutation{

  let dataConnect: DataConnect

  init(dataConnect: DataConnect) {
    self.dataConnect = dataConnect
  }

  public static let OperationName = "UpdatePhotoCondition"

  public typealias Ref = MutationRef<UpdatePhotoConditionMutation.Data,UpdatePhotoConditionMutation.Variables>

  public struct Variables: OperationVariable {
  
        
        public var
photoConditionId: UUID

  
        @OptionalVariable
        public var
name: String?

  
        @OptionalVariable
        public var
referenceImagePath: String?

  
        @OptionalVariable
        public var
threshold: Double?


    
    
    
    public init (
        
photoConditionId: UUID

        
        
        ,
        _ optionalVars: ((inout Variables)->())? = nil
        ) {
        self.photoConditionId = photoConditionId
        

        
        if let optionalVars {
            optionalVars(&self)
        }
        
    }

    public static func == (lhs: Variables, rhs: Variables) -> Bool {
      
        return lhs.photoConditionId == rhs.photoConditionId && 
              lhs.name == rhs.name && 
              lhs.referenceImagePath == rhs.referenceImagePath && 
              lhs.threshold == rhs.threshold
              
    }

    
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(photoConditionId)
  
  hasher.combine(name)
  
  hasher.combine(referenceImagePath)
  
  hasher.combine(threshold)
  
}

    enum CodingKeys: String, CodingKey {
      
      case photoConditionId
      
      case name
      
      case referenceImagePath
      
      case threshold
      
    }

    public func encode(to encoder: Encoder) throws {
      var container = encoder.container(keyedBy: CodingKeys.self)
      let codecHelper = CodecHelper<CodingKeys>()
      
      
      try codecHelper.encode(photoConditionId, forKey: .photoConditionId, container: &container)
      
      
      if $name.isSet { 
      try codecHelper.encode(name, forKey: .name, container: &container)
      }
      
      if $referenceImagePath.isSet { 
      try codecHelper.encode(referenceImagePath, forKey: .referenceImagePath, container: &container)
      }
      
      if $threshold.isSet { 
      try codecHelper.encode(threshold, forKey: .threshold, container: &container)
      }
      
    }

  }

  public struct Data: Decodable, Sendable {


public var 
updated: AnyValue?

  }

  public func ref(
        
photoConditionId: UUID

        
        ,
        _ optionalVars: ((inout UpdatePhotoConditionMutation.Variables)->())? = nil
        ) -> MutationRef<UpdatePhotoConditionMutation.Data,UpdatePhotoConditionMutation.Variables>  {
        var variables = UpdatePhotoConditionMutation.Variables(photoConditionId:photoConditionId)
        
        if let optionalVars {
            optionalVars(&variables)
        }
        

        let ref = dataConnect.mutation(name: "UpdatePhotoCondition", variables: variables, resultsDataType:UpdatePhotoConditionMutation.Data.self)
        return ref as MutationRef<UpdatePhotoConditionMutation.Data,UpdatePhotoConditionMutation.Variables>
   }

  @MainActor
   public func execute( 
        
photoConditionId: UUID

        
        ,
        _ optionalVars: (@MainActor (inout UpdatePhotoConditionMutation.Variables)->())? = nil
        ) async throws -> OperationResult<UpdatePhotoConditionMutation.Data> {
        var variables = UpdatePhotoConditionMutation.Variables(photoConditionId:photoConditionId)
        
        if let optionalVars {
            optionalVars(&variables)
        }
        

        let ref = dataConnect.mutation(name: "UpdatePhotoCondition", variables: variables, resultsDataType:UpdatePhotoConditionMutation.Data.self)
        
        return try await ref.execute()
        
   }
}






public class DeletePhotoConditionMutation{

  let dataConnect: DataConnect

  init(dataConnect: DataConnect) {
    self.dataConnect = dataConnect
  }

  public static let OperationName = "DeletePhotoCondition"

  public typealias Ref = MutationRef<DeletePhotoConditionMutation.Data,DeletePhotoConditionMutation.Variables>

  public struct Variables: OperationVariable {
  
        
        public var
photoConditionId: UUID


    
    
    
    public init (
        
photoConditionId: UUID

        
        ) {
        self.photoConditionId = photoConditionId
        

        
    }

    public static func == (lhs: Variables, rhs: Variables) -> Bool {
      
        return lhs.photoConditionId == rhs.photoConditionId
              
    }

    
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(photoConditionId)
  
}

    enum CodingKeys: String, CodingKey {
      
      case photoConditionId
      
    }

    public func encode(to encoder: Encoder) throws {
      var container = encoder.container(keyedBy: CodingKeys.self)
      let codecHelper = CodecHelper<CodingKeys>()
      
      
      try codecHelper.encode(photoConditionId, forKey: .photoConditionId, container: &container)
      
      
    }

  }

  public struct Data: Decodable, Sendable {


public var 
deleted: AnyValue?

  }

  public func ref(
        
photoConditionId: UUID

        ) -> MutationRef<DeletePhotoConditionMutation.Data,DeletePhotoConditionMutation.Variables>  {
        var variables = DeletePhotoConditionMutation.Variables(photoConditionId:photoConditionId)
        

        let ref = dataConnect.mutation(name: "DeletePhotoCondition", variables: variables, resultsDataType:DeletePhotoConditionMutation.Data.self)
        return ref as MutationRef<DeletePhotoConditionMutation.Data,DeletePhotoConditionMutation.Variables>
   }

  @MainActor
   public func execute( 
        
photoConditionId: UUID

        ) async throws -> OperationResult<DeletePhotoConditionMutation.Data> {
        var variables = DeletePhotoConditionMutation.Variables(photoConditionId:photoConditionId)
        

        let ref = dataConnect.mutation(name: "DeletePhotoCondition", variables: variables, resultsDataType:DeletePhotoConditionMutation.Data.self)
        
        return try await ref.execute()
        
   }
}






public class CompletePhotoConditionMutation{

  let dataConnect: DataConnect

  init(dataConnect: DataConnect) {
    self.dataConnect = dataConnect
  }

  public static let OperationName = "CompletePhotoCondition"

  public typealias Ref = MutationRef<CompletePhotoConditionMutation.Data,CompletePhotoConditionMutation.Variables>

  public struct Variables: OperationVariable {
  
        
        public var
photoConditionId: UUID


    
    
    
    public init (
        
photoConditionId: UUID

        
        ) {
        self.photoConditionId = photoConditionId
        

        
    }

    public static func == (lhs: Variables, rhs: Variables) -> Bool {
      
        return lhs.photoConditionId == rhs.photoConditionId
              
    }

    
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(photoConditionId)
  
}

    enum CodingKeys: String, CodingKey {
      
      case photoConditionId
      
    }

    public func encode(to encoder: Encoder) throws {
      var container = encoder.container(keyedBy: CodingKeys.self)
      let codecHelper = CodecHelper<CodingKeys>()
      
      
      try codecHelper.encode(photoConditionId, forKey: .photoConditionId, container: &container)
      
      
    }

  }

  public struct Data: Decodable, Sendable {


public var 
result: AnyValue?

  }

  public func ref(
        
photoConditionId: UUID

        ) -> MutationRef<CompletePhotoConditionMutation.Data,CompletePhotoConditionMutation.Variables>  {
        var variables = CompletePhotoConditionMutation.Variables(photoConditionId:photoConditionId)
        

        let ref = dataConnect.mutation(name: "CompletePhotoCondition", variables: variables, resultsDataType:CompletePhotoConditionMutation.Data.self)
        return ref as MutationRef<CompletePhotoConditionMutation.Data,CompletePhotoConditionMutation.Variables>
   }

  @MainActor
   public func execute( 
        
photoConditionId: UUID

        ) async throws -> OperationResult<CompletePhotoConditionMutation.Data> {
        var variables = CompletePhotoConditionMutation.Variables(photoConditionId:photoConditionId)
        

        let ref = dataConnect.mutation(name: "CompletePhotoCondition", variables: variables, resultsDataType:CompletePhotoConditionMutation.Data.self)
        
        return try await ref.execute()
        
   }
}






public class CreateQuestionConditionMutation{

  let dataConnect: DataConnect

  init(dataConnect: DataConnect) {
    self.dataConnect = dataConnect
  }

  public static let OperationName = "CreateQuestionCondition"

  public typealias Ref = MutationRef<CreateQuestionConditionMutation.Data,CreateQuestionConditionMutation.Variables>

  public struct Variables: OperationVariable {
  
        
        public var
clueId: UUID

  
        
        public var
question: String

  
        
        public var
answer: String

  
        @OptionalVariable
        public var
hint: String?


    
    
    
    public init (
        
clueId: UUID
,
        
question: String
,
        
answer: String

        
        
        ,
        _ optionalVars: ((inout Variables)->())? = nil
        ) {
        self.clueId = clueId
        self.question = question
        self.answer = answer
        

        
        if let optionalVars {
            optionalVars(&self)
        }
        
    }

    public static func == (lhs: Variables, rhs: Variables) -> Bool {
      
        return lhs.clueId == rhs.clueId && 
              lhs.question == rhs.question && 
              lhs.answer == rhs.answer && 
              lhs.hint == rhs.hint
              
    }

    
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(clueId)
  
  hasher.combine(question)
  
  hasher.combine(answer)
  
  hasher.combine(hint)
  
}

    enum CodingKeys: String, CodingKey {
      
      case clueId
      
      case question
      
      case answer
      
      case hint
      
    }

    public func encode(to encoder: Encoder) throws {
      var container = encoder.container(keyedBy: CodingKeys.self)
      let codecHelper = CodecHelper<CodingKeys>()
      
      
      try codecHelper.encode(clueId, forKey: .clueId, container: &container)
      
      
      
      try codecHelper.encode(question, forKey: .question, container: &container)
      
      
      
      try codecHelper.encode(answer, forKey: .answer, container: &container)
      
      
      if $hint.isSet { 
      try codecHelper.encode(hint, forKey: .hint, container: &container)
      }
      
    }

  }

  public struct Data: Decodable, Sendable {


public var 
questionCondition: AnyValue?

  }

  public func ref(
        
clueId: UUID
,
question: String
,
answer: String

        
        ,
        _ optionalVars: ((inout CreateQuestionConditionMutation.Variables)->())? = nil
        ) -> MutationRef<CreateQuestionConditionMutation.Data,CreateQuestionConditionMutation.Variables>  {
        var variables = CreateQuestionConditionMutation.Variables(clueId:clueId,question:question,answer:answer)
        
        if let optionalVars {
            optionalVars(&variables)
        }
        

        let ref = dataConnect.mutation(name: "CreateQuestionCondition", variables: variables, resultsDataType:CreateQuestionConditionMutation.Data.self)
        return ref as MutationRef<CreateQuestionConditionMutation.Data,CreateQuestionConditionMutation.Variables>
   }

  @MainActor
   public func execute( 
        
clueId: UUID
,
question: String
,
answer: String

        
        ,
        _ optionalVars: (@MainActor (inout CreateQuestionConditionMutation.Variables)->())? = nil
        ) async throws -> OperationResult<CreateQuestionConditionMutation.Data> {
        var variables = CreateQuestionConditionMutation.Variables(clueId:clueId,question:question,answer:answer)
        
        if let optionalVars {
            optionalVars(&variables)
        }
        

        let ref = dataConnect.mutation(name: "CreateQuestionCondition", variables: variables, resultsDataType:CreateQuestionConditionMutation.Data.self)
        
        return try await ref.execute()
        
   }
}






public class UpdateQuestionConditionMutation{

  let dataConnect: DataConnect

  init(dataConnect: DataConnect) {
    self.dataConnect = dataConnect
  }

  public static let OperationName = "UpdateQuestionCondition"

  public typealias Ref = MutationRef<UpdateQuestionConditionMutation.Data,UpdateQuestionConditionMutation.Variables>

  public struct Variables: OperationVariable {
  
        
        public var
questionConditionId: UUID

  
        @OptionalVariable
        public var
question: String?

  
        @OptionalVariable
        public var
answer: String?

  
        @OptionalVariable
        public var
hint: String?


    
    
    
    public init (
        
questionConditionId: UUID

        
        
        ,
        _ optionalVars: ((inout Variables)->())? = nil
        ) {
        self.questionConditionId = questionConditionId
        

        
        if let optionalVars {
            optionalVars(&self)
        }
        
    }

    public static func == (lhs: Variables, rhs: Variables) -> Bool {
      
        return lhs.questionConditionId == rhs.questionConditionId && 
              lhs.question == rhs.question && 
              lhs.answer == rhs.answer && 
              lhs.hint == rhs.hint
              
    }

    
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(questionConditionId)
  
  hasher.combine(question)
  
  hasher.combine(answer)
  
  hasher.combine(hint)
  
}

    enum CodingKeys: String, CodingKey {
      
      case questionConditionId
      
      case question
      
      case answer
      
      case hint
      
    }

    public func encode(to encoder: Encoder) throws {
      var container = encoder.container(keyedBy: CodingKeys.self)
      let codecHelper = CodecHelper<CodingKeys>()
      
      
      try codecHelper.encode(questionConditionId, forKey: .questionConditionId, container: &container)
      
      
      if $question.isSet { 
      try codecHelper.encode(question, forKey: .question, container: &container)
      }
      
      if $answer.isSet { 
      try codecHelper.encode(answer, forKey: .answer, container: &container)
      }
      
      if $hint.isSet { 
      try codecHelper.encode(hint, forKey: .hint, container: &container)
      }
      
    }

  }

  public struct Data: Decodable, Sendable {


public var 
updated: AnyValue?

  }

  public func ref(
        
questionConditionId: UUID

        
        ,
        _ optionalVars: ((inout UpdateQuestionConditionMutation.Variables)->())? = nil
        ) -> MutationRef<UpdateQuestionConditionMutation.Data,UpdateQuestionConditionMutation.Variables>  {
        var variables = UpdateQuestionConditionMutation.Variables(questionConditionId:questionConditionId)
        
        if let optionalVars {
            optionalVars(&variables)
        }
        

        let ref = dataConnect.mutation(name: "UpdateQuestionCondition", variables: variables, resultsDataType:UpdateQuestionConditionMutation.Data.self)
        return ref as MutationRef<UpdateQuestionConditionMutation.Data,UpdateQuestionConditionMutation.Variables>
   }

  @MainActor
   public func execute( 
        
questionConditionId: UUID

        
        ,
        _ optionalVars: (@MainActor (inout UpdateQuestionConditionMutation.Variables)->())? = nil
        ) async throws -> OperationResult<UpdateQuestionConditionMutation.Data> {
        var variables = UpdateQuestionConditionMutation.Variables(questionConditionId:questionConditionId)
        
        if let optionalVars {
            optionalVars(&variables)
        }
        

        let ref = dataConnect.mutation(name: "UpdateQuestionCondition", variables: variables, resultsDataType:UpdateQuestionConditionMutation.Data.self)
        
        return try await ref.execute()
        
   }
}






public class DeleteQuestionConditionMutation{

  let dataConnect: DataConnect

  init(dataConnect: DataConnect) {
    self.dataConnect = dataConnect
  }

  public static let OperationName = "DeleteQuestionCondition"

  public typealias Ref = MutationRef<DeleteQuestionConditionMutation.Data,DeleteQuestionConditionMutation.Variables>

  public struct Variables: OperationVariable {
  
        
        public var
questionConditionId: UUID


    
    
    
    public init (
        
questionConditionId: UUID

        
        ) {
        self.questionConditionId = questionConditionId
        

        
    }

    public static func == (lhs: Variables, rhs: Variables) -> Bool {
      
        return lhs.questionConditionId == rhs.questionConditionId
              
    }

    
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(questionConditionId)
  
}

    enum CodingKeys: String, CodingKey {
      
      case questionConditionId
      
    }

    public func encode(to encoder: Encoder) throws {
      var container = encoder.container(keyedBy: CodingKeys.self)
      let codecHelper = CodecHelper<CodingKeys>()
      
      
      try codecHelper.encode(questionConditionId, forKey: .questionConditionId, container: &container)
      
      
    }

  }

  public struct Data: Decodable, Sendable {


public var 
deleted: AnyValue?

  }

  public func ref(
        
questionConditionId: UUID

        ) -> MutationRef<DeleteQuestionConditionMutation.Data,DeleteQuestionConditionMutation.Variables>  {
        var variables = DeleteQuestionConditionMutation.Variables(questionConditionId:questionConditionId)
        

        let ref = dataConnect.mutation(name: "DeleteQuestionCondition", variables: variables, resultsDataType:DeleteQuestionConditionMutation.Data.self)
        return ref as MutationRef<DeleteQuestionConditionMutation.Data,DeleteQuestionConditionMutation.Variables>
   }

  @MainActor
   public func execute( 
        
questionConditionId: UUID

        ) async throws -> OperationResult<DeleteQuestionConditionMutation.Data> {
        var variables = DeleteQuestionConditionMutation.Variables(questionConditionId:questionConditionId)
        

        let ref = dataConnect.mutation(name: "DeleteQuestionCondition", variables: variables, resultsDataType:DeleteQuestionConditionMutation.Data.self)
        
        return try await ref.execute()
        
   }
}






public class CompleteQuestionConditionMutation{

  let dataConnect: DataConnect

  init(dataConnect: DataConnect) {
    self.dataConnect = dataConnect
  }

  public static let OperationName = "CompleteQuestionCondition"

  public typealias Ref = MutationRef<CompleteQuestionConditionMutation.Data,CompleteQuestionConditionMutation.Variables>

  public struct Variables: OperationVariable {
  
        
        public var
questionConditionId: UUID

  
        
        public var
response: String


    
    
    
    public init (
        
questionConditionId: UUID
,
        
response: String

        
        ) {
        self.questionConditionId = questionConditionId
        self.response = response
        

        
    }

    public static func == (lhs: Variables, rhs: Variables) -> Bool {
      
        return lhs.questionConditionId == rhs.questionConditionId && 
              lhs.response == rhs.response
              
    }

    
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(questionConditionId)
  
  hasher.combine(response)
  
}

    enum CodingKeys: String, CodingKey {
      
      case questionConditionId
      
      case response
      
    }

    public func encode(to encoder: Encoder) throws {
      var container = encoder.container(keyedBy: CodingKeys.self)
      let codecHelper = CodecHelper<CodingKeys>()
      
      
      try codecHelper.encode(questionConditionId, forKey: .questionConditionId, container: &container)
      
      
      
      try codecHelper.encode(response, forKey: .response, container: &container)
      
      
    }

  }

  public struct Data: Decodable, Sendable {


public var 
result: AnyValue?

  }

  public func ref(
        
questionConditionId: UUID
,
response: String

        ) -> MutationRef<CompleteQuestionConditionMutation.Data,CompleteQuestionConditionMutation.Variables>  {
        var variables = CompleteQuestionConditionMutation.Variables(questionConditionId:questionConditionId,response:response)
        

        let ref = dataConnect.mutation(name: "CompleteQuestionCondition", variables: variables, resultsDataType:CompleteQuestionConditionMutation.Data.self)
        return ref as MutationRef<CompleteQuestionConditionMutation.Data,CompleteQuestionConditionMutation.Variables>
   }

  @MainActor
   public func execute( 
        
questionConditionId: UUID
,
response: String

        ) async throws -> OperationResult<CompleteQuestionConditionMutation.Data> {
        var variables = CompleteQuestionConditionMutation.Variables(questionConditionId:questionConditionId,response:response)
        

        let ref = dataConnect.mutation(name: "CompleteQuestionCondition", variables: variables, resultsDataType:CompleteQuestionConditionMutation.Data.self)
        
        return try await ref.execute()
        
   }
}






public class CloneAdventureMutation{

  let dataConnect: DataConnect

  init(dataConnect: DataConnect) {
    self.dataConnect = dataConnect
  }

  public static let OperationName = "CloneAdventure"

  public typealias Ref = MutationRef<CloneAdventureMutation.Data,CloneAdventureMutation.Variables>

  public struct Variables: OperationVariable {
  
        
        public var
sourceAdventureId: UUID


    
    
    
    public init (
        
sourceAdventureId: UUID

        
        ) {
        self.sourceAdventureId = sourceAdventureId
        

        
    }

    public static func == (lhs: Variables, rhs: Variables) -> Bool {
      
        return lhs.sourceAdventureId == rhs.sourceAdventureId
              
    }

    
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(sourceAdventureId)
  
}

    enum CodingKeys: String, CodingKey {
      
      case sourceAdventureId
      
    }

    public func encode(to encoder: Encoder) throws {
      var container = encoder.container(keyedBy: CodingKeys.self)
      let codecHelper = CodecHelper<CodingKeys>()
      
      
      try codecHelper.encode(sourceAdventureId, forKey: .sourceAdventureId, container: &container)
      
      
    }

  }

  public struct Data: Decodable, Sendable {


public var 
adventure: AnyValue?

  }

  public func ref(
        
sourceAdventureId: UUID

        ) -> MutationRef<CloneAdventureMutation.Data,CloneAdventureMutation.Variables>  {
        var variables = CloneAdventureMutation.Variables(sourceAdventureId:sourceAdventureId)
        

        let ref = dataConnect.mutation(name: "CloneAdventure", variables: variables, resultsDataType:CloneAdventureMutation.Data.self)
        return ref as MutationRef<CloneAdventureMutation.Data,CloneAdventureMutation.Variables>
   }

  @MainActor
   public func execute( 
        
sourceAdventureId: UUID

        ) async throws -> OperationResult<CloneAdventureMutation.Data> {
        var variables = CloneAdventureMutation.Variables(sourceAdventureId:sourceAdventureId)
        

        let ref = dataConnect.mutation(name: "CloneAdventure", variables: variables, resultsDataType:CloneAdventureMutation.Data.self)
        
        return try await ref.execute()
        
   }
}






public class GetMyProfileQuery{

  let dataConnect: DataConnect

  init(dataConnect: DataConnect) {
    self.dataConnect = dataConnect
  }

  public static let OperationName = "GetMyProfile"

  public typealias Ref = QueryRefObservation<GetMyProfileQuery.Data,GetMyProfileQuery.Variables>

  public struct Variables: OperationVariable {

    
    
  }

  public struct Data: Decodable, Sendable {




public struct User: Decodable, Sendable ,Hashable, Equatable, Identifiable {
  


public var 
id: String



public var 
username: String



public var 
nickname: String



public var 
avatarUrl: String?



public var 
motto: String?



public var 
intro: String?



public var 
createdAt: Timestamp


  
  public var userKey: UserKey {
    return UserKey(
      
      id: id
    )
  }

  
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(id)
  
}
public static func == (lhs: User, rhs: User) -> Bool {
    
    return lhs.id == rhs.id 
        
  }

  

  
  enum CodingKeys: String, CodingKey {
    
    case id
    
    case username
    
    case nickname
    
    case avatarUrl
    
    case motto
    
    case intro
    
    case createdAt
    
  }

  public init(from decoder: any Decoder) throws {
    var container = try decoder.container(keyedBy: CodingKeys.self)
    let codecHelper = CodecHelper<CodingKeys>()

    
    
    self.id = try codecHelper.decode(String.self, forKey: .id, container: &container)
    
    
    
    self.username = try codecHelper.decode(String.self, forKey: .username, container: &container)
    
    
    
    self.nickname = try codecHelper.decode(String.self, forKey: .nickname, container: &container)
    
    
    
    self.avatarUrl = try codecHelper.decode(String?.self, forKey: .avatarUrl, container: &container)
    
    
    
    self.motto = try codecHelper.decode(String?.self, forKey: .motto, container: &container)
    
    
    
    self.intro = try codecHelper.decode(String?.self, forKey: .intro, container: &container)
    
    
    
    self.createdAt = try codecHelper.decode(Timestamp.self, forKey: .createdAt, container: &container)
    
    
  }
}
public var 
user: User?

  }

  public func ref(
        
        ) -> QueryRefObservation<GetMyProfileQuery.Data,GetMyProfileQuery.Variables>  {
        var variables = GetMyProfileQuery.Variables()
        

        let ref = dataConnect.query(name: "GetMyProfile", variables: variables, resultsDataType:GetMyProfileQuery.Data.self, publisher: .observableMacro)
        return ref as! QueryRefObservation<GetMyProfileQuery.Data,GetMyProfileQuery.Variables>
   }

  @MainActor
   public func execute( fetchPolicy: QueryFetchPolicy = .preferCache,  
        
        ) async throws -> OperationResult<GetMyProfileQuery.Data> {
        var variables = GetMyProfileQuery.Variables()
        

        let ref = dataConnect.query(name: "GetMyProfile", variables: variables, resultsDataType:GetMyProfileQuery.Data.self, publisher: .observableMacro)
        
        let refCast = ref as! QueryRefObservation<GetMyProfileQuery.Data,GetMyProfileQuery.Variables>
        return try await refCast.execute(fetchPolicy: fetchPolicy)
        
   }
}






public class GetPublicUserProfileQuery{

  let dataConnect: DataConnect

  init(dataConnect: DataConnect) {
    self.dataConnect = dataConnect
  }

  public static let OperationName = "GetPublicUserProfile"

  public typealias Ref = QueryRefObservation<GetPublicUserProfileQuery.Data,GetPublicUserProfileQuery.Variables>

  public struct Variables: OperationVariable {
  
        
        public var
userId: String


    
    
    
    public init (
        
userId: String

        
        ) {
        self.userId = userId
        

        
    }

    public static func == (lhs: Variables, rhs: Variables) -> Bool {
      
        return lhs.userId == rhs.userId
              
    }

    
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(userId)
  
}

    enum CodingKeys: String, CodingKey {
      
      case userId
      
    }

    public func encode(to encoder: Encoder) throws {
      var container = encoder.container(keyedBy: CodingKeys.self)
      let codecHelper = CodecHelper<CodingKeys>()
      
      
      try codecHelper.encode(userId, forKey: .userId, container: &container)
      
      
    }

  }

  public struct Data: Decodable, Sendable {




public struct User: Decodable, Sendable  {
  


public var 
username: String



public var 
nickname: String



public var 
avatarUrl: String?



public var 
motto: String?



public var 
intro: String?


  

  
  enum CodingKeys: String, CodingKey {
    
    case username
    
    case nickname
    
    case avatarUrl
    
    case motto
    
    case intro
    
  }

  public init(from decoder: any Decoder) throws {
    var container = try decoder.container(keyedBy: CodingKeys.self)
    let codecHelper = CodecHelper<CodingKeys>()

    
    
    self.username = try codecHelper.decode(String.self, forKey: .username, container: &container)
    
    
    
    self.nickname = try codecHelper.decode(String.self, forKey: .nickname, container: &container)
    
    
    
    self.avatarUrl = try codecHelper.decode(String?.self, forKey: .avatarUrl, container: &container)
    
    
    
    self.motto = try codecHelper.decode(String?.self, forKey: .motto, container: &container)
    
    
    
    self.intro = try codecHelper.decode(String?.self, forKey: .intro, container: &container)
    
    
  }
}
public var 
user: User?

  }

  public func ref(
        
userId: String

        ) -> QueryRefObservation<GetPublicUserProfileQuery.Data,GetPublicUserProfileQuery.Variables>  {
        var variables = GetPublicUserProfileQuery.Variables(userId:userId)
        

        let ref = dataConnect.query(name: "GetPublicUserProfile", variables: variables, resultsDataType:GetPublicUserProfileQuery.Data.self, publisher: .observableMacro)
        return ref as! QueryRefObservation<GetPublicUserProfileQuery.Data,GetPublicUserProfileQuery.Variables>
   }

  @MainActor
   public func execute( fetchPolicy: QueryFetchPolicy = .preferCache,  
        
userId: String

        ) async throws -> OperationResult<GetPublicUserProfileQuery.Data> {
        var variables = GetPublicUserProfileQuery.Variables(userId:userId)
        

        let ref = dataConnect.query(name: "GetPublicUserProfile", variables: variables, resultsDataType:GetPublicUserProfileQuery.Data.self, publisher: .observableMacro)
        
        let refCast = ref as! QueryRefObservation<GetPublicUserProfileQuery.Data,GetPublicUserProfileQuery.Variables>
        return try await refCast.execute(fetchPolicy: fetchPolicy)
        
   }
}






public class GetMyAdventuresQuery{

  let dataConnect: DataConnect

  init(dataConnect: DataConnect) {
    self.dataConnect = dataConnect
  }

  public static let OperationName = "GetMyAdventures"

  public typealias Ref = QueryRefObservation<GetMyAdventuresQuery.Data,GetMyAdventuresQuery.Variables>

  public struct Variables: OperationVariable {
  
        @OptionalVariable
        public var
limit: Int?

  
        @OptionalVariable
        public var
offset: Int?


    
    
    
    public init (
        
        
        
        _ optionalVars: ((inout Variables)->())? = nil
        ) {
        

        
        if let optionalVars {
            optionalVars(&self)
        }
        
    }

    public static func == (lhs: Variables, rhs: Variables) -> Bool {
      
        return lhs.limit == rhs.limit && 
              lhs.offset == rhs.offset
              
    }

    
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(limit)
  
  hasher.combine(offset)
  
}

    enum CodingKeys: String, CodingKey {
      
      case limit
      
      case offset
      
    }

    public func encode(to encoder: Encoder) throws {
      var container = encoder.container(keyedBy: CodingKeys.self)
      let codecHelper = CodecHelper<CodingKeys>()
      
      if $limit.isSet { 
      try codecHelper.encode(limit, forKey: .limit, container: &container)
      }
      
      if $offset.isSet { 
      try codecHelper.encode(offset, forKey: .offset, container: &container)
      }
      
    }

  }

  public struct Data: Decodable, Sendable {




public struct Adventure: Decodable, Sendable ,Hashable, Equatable, Identifiable {
  


public var 
id: UUID



public var 
name: String



public var 
brief: String?



public var 
types: [AdventureType]



public var 
image: String?



public var 
dayCount: Int



public var 
visibility: AdventureVisibility



public var 
progressStatus: ProgressStatus



public var 
lifecycleStatus: AdventureLifecycleStatus



public var 
createdAt: Timestamp



public var 
updatedAt: Timestamp


  
  public var adventureKey: AdventureKey {
    return AdventureKey(
      
      id: id
    )
  }

  
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(id)
  
}
public static func == (lhs: Adventure, rhs: Adventure) -> Bool {
    
    return lhs.id == rhs.id 
        
  }

  

  
  enum CodingKeys: String, CodingKey {
    
    case id
    
    case name
    
    case brief
    
    case types
    
    case image
    
    case dayCount
    
    case visibility
    
    case progressStatus
    
    case lifecycleStatus
    
    case createdAt
    
    case updatedAt
    
  }

  public init(from decoder: any Decoder) throws {
    var container = try decoder.container(keyedBy: CodingKeys.self)
    let codecHelper = CodecHelper<CodingKeys>()

    
    
    self.id = try codecHelper.decode(UUID.self, forKey: .id, container: &container)
    
    
    
    self.name = try codecHelper.decode(String.self, forKey: .name, container: &container)
    
    
    
    self.brief = try codecHelper.decode(String?.self, forKey: .brief, container: &container)
    
    
    self.types = try codecHelper.decode([AdventureType].self, forKey: .types, container: &container)
    
    
    
    self.image = try codecHelper.decode(String?.self, forKey: .image, container: &container)
    
    
    
    self.dayCount = try codecHelper.decode(Int.self, forKey: .dayCount, container: &container)
    
    
    
    self.visibility = try codecHelper.decode(AdventureVisibility.self, forKey: .visibility, container: &container)
    
    
    
    self.progressStatus = try codecHelper.decode(ProgressStatus.self, forKey: .progressStatus, container: &container)
    
    
    
    self.lifecycleStatus = try codecHelper.decode(AdventureLifecycleStatus.self, forKey: .lifecycleStatus, container: &container)
    
    
    
    self.createdAt = try codecHelper.decode(Timestamp.self, forKey: .createdAt, container: &container)
    
    
    
    self.updatedAt = try codecHelper.decode(Timestamp.self, forKey: .updatedAt, container: &container)
    
    
  }
}
public var 
adventures: [Adventure]





public struct AdventureTotal: Decodable, Sendable  {
  


public var 
_count: Int


  

  
  enum CodingKeys: String, CodingKey {
    
    case _count
    
  }

  public init(from decoder: any Decoder) throws {
    var container = try decoder.container(keyedBy: CodingKeys.self)
    let codecHelper = CodecHelper<CodingKeys>()

    
    
    self._count = try codecHelper.decode(Int.self, forKey: ._count, container: &container)
    
    
  }
}
public var 
total: [AdventureTotal]

  }

  public func ref(
        
        
        
        _ optionalVars: ((inout GetMyAdventuresQuery.Variables)->())? = nil
        ) -> QueryRefObservation<GetMyAdventuresQuery.Data,GetMyAdventuresQuery.Variables>  {
        var variables = GetMyAdventuresQuery.Variables()
        
        if let optionalVars {
            optionalVars(&variables)
        }
        

        let ref = dataConnect.query(name: "GetMyAdventures", variables: variables, resultsDataType:GetMyAdventuresQuery.Data.self, publisher: .observableMacro)
        return ref as! QueryRefObservation<GetMyAdventuresQuery.Data,GetMyAdventuresQuery.Variables>
   }

  @MainActor
   public func execute( fetchPolicy: QueryFetchPolicy = .preferCache,  
        
        
        
        _ optionalVars: (@MainActor (inout GetMyAdventuresQuery.Variables)->())? = nil
        ) async throws -> OperationResult<GetMyAdventuresQuery.Data> {
        var variables = GetMyAdventuresQuery.Variables()
        
        if let optionalVars {
            optionalVars(&variables)
        }
        

        let ref = dataConnect.query(name: "GetMyAdventures", variables: variables, resultsDataType:GetMyAdventuresQuery.Data.self, publisher: .observableMacro)
        
        let refCast = ref as! QueryRefObservation<GetMyAdventuresQuery.Data,GetMyAdventuresQuery.Variables>
        return try await refCast.execute(fetchPolicy: fetchPolicy)
        
   }
}






public class BrowsePublicAdventuresQuery{

  let dataConnect: DataConnect

  init(dataConnect: DataConnect) {
    self.dataConnect = dataConnect
  }

  public static let OperationName = "BrowsePublicAdventures"

  public typealias Ref = QueryRefObservation<BrowsePublicAdventuresQuery.Data,BrowsePublicAdventuresQuery.Variables>

  public struct Variables: OperationVariable {
  
        @OptionalVariable
        public var
limit: Int?

  
        @OptionalVariable
        public var
offset: Int?


    
    
    
    public init (
        
        
        
        _ optionalVars: ((inout Variables)->())? = nil
        ) {
        

        
        if let optionalVars {
            optionalVars(&self)
        }
        
    }

    public static func == (lhs: Variables, rhs: Variables) -> Bool {
      
        return lhs.limit == rhs.limit && 
              lhs.offset == rhs.offset
              
    }

    
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(limit)
  
  hasher.combine(offset)
  
}

    enum CodingKeys: String, CodingKey {
      
      case limit
      
      case offset
      
    }

    public func encode(to encoder: Encoder) throws {
      var container = encoder.container(keyedBy: CodingKeys.self)
      let codecHelper = CodecHelper<CodingKeys>()
      
      if $limit.isSet { 
      try codecHelper.encode(limit, forKey: .limit, container: &container)
      }
      
      if $offset.isSet { 
      try codecHelper.encode(offset, forKey: .offset, container: &container)
      }
      
    }

  }

  public struct Data: Decodable, Sendable {




public struct Adventure: Decodable, Sendable ,Hashable, Equatable, Identifiable {
  


public var 
id: UUID



public var 
name: String



public var 
brief: String?



public var 
types: [AdventureType]



public var 
image: String?



public var 
dayCount: Int



public var 
createdAt: Timestamp


  
  public var adventureKey: AdventureKey {
    return AdventureKey(
      
      id: id
    )
  }

  
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(id)
  
}
public static func == (lhs: Adventure, rhs: Adventure) -> Bool {
    
    return lhs.id == rhs.id 
        
  }

  

  
  enum CodingKeys: String, CodingKey {
    
    case id
    
    case name
    
    case brief
    
    case types
    
    case image
    
    case dayCount
    
    case createdAt
    
  }

  public init(from decoder: any Decoder) throws {
    var container = try decoder.container(keyedBy: CodingKeys.self)
    let codecHelper = CodecHelper<CodingKeys>()

    
    
    self.id = try codecHelper.decode(UUID.self, forKey: .id, container: &container)
    
    
    
    self.name = try codecHelper.decode(String.self, forKey: .name, container: &container)
    
    
    
    self.brief = try codecHelper.decode(String?.self, forKey: .brief, container: &container)
    
    
    self.types = try codecHelper.decode([AdventureType].self, forKey: .types, container: &container)
    
    
    
    self.image = try codecHelper.decode(String?.self, forKey: .image, container: &container)
    
    
    
    self.dayCount = try codecHelper.decode(Int.self, forKey: .dayCount, container: &container)
    
    
    
    self.createdAt = try codecHelper.decode(Timestamp.self, forKey: .createdAt, container: &container)
    
    
  }
}
public var 
adventures: [Adventure]





public struct AdventureTotal: Decodable, Sendable  {
  


public var 
_count: Int


  

  
  enum CodingKeys: String, CodingKey {
    
    case _count
    
  }

  public init(from decoder: any Decoder) throws {
    var container = try decoder.container(keyedBy: CodingKeys.self)
    let codecHelper = CodecHelper<CodingKeys>()

    
    
    self._count = try codecHelper.decode(Int.self, forKey: ._count, container: &container)
    
    
  }
}
public var 
total: [AdventureTotal]

  }

  public func ref(
        
        
        
        _ optionalVars: ((inout BrowsePublicAdventuresQuery.Variables)->())? = nil
        ) -> QueryRefObservation<BrowsePublicAdventuresQuery.Data,BrowsePublicAdventuresQuery.Variables>  {
        var variables = BrowsePublicAdventuresQuery.Variables()
        
        if let optionalVars {
            optionalVars(&variables)
        }
        

        let ref = dataConnect.query(name: "BrowsePublicAdventures", variables: variables, resultsDataType:BrowsePublicAdventuresQuery.Data.self, publisher: .observableMacro)
        return ref as! QueryRefObservation<BrowsePublicAdventuresQuery.Data,BrowsePublicAdventuresQuery.Variables>
   }

  @MainActor
   public func execute( fetchPolicy: QueryFetchPolicy = .preferCache,  
        
        
        
        _ optionalVars: (@MainActor (inout BrowsePublicAdventuresQuery.Variables)->())? = nil
        ) async throws -> OperationResult<BrowsePublicAdventuresQuery.Data> {
        var variables = BrowsePublicAdventuresQuery.Variables()
        
        if let optionalVars {
            optionalVars(&variables)
        }
        

        let ref = dataConnect.query(name: "BrowsePublicAdventures", variables: variables, resultsDataType:BrowsePublicAdventuresQuery.Data.self, publisher: .observableMacro)
        
        let refCast = ref as! QueryRefObservation<BrowsePublicAdventuresQuery.Data,BrowsePublicAdventuresQuery.Variables>
        return try await refCast.execute(fetchPolicy: fetchPolicy)
        
   }
}






public class GetMyAdventureOverviewQuery{

  let dataConnect: DataConnect

  init(dataConnect: DataConnect) {
    self.dataConnect = dataConnect
  }

  public static let OperationName = "GetMyAdventureOverview"

  public typealias Ref = QueryRefObservation<GetMyAdventureOverviewQuery.Data,GetMyAdventureOverviewQuery.Variables>

  public struct Variables: OperationVariable {
  
        
        public var
id: UUID


    
    
    
    public init (
        
id: UUID

        
        ) {
        self.id = id
        

        
    }

    public static func == (lhs: Variables, rhs: Variables) -> Bool {
      
        return lhs.id == rhs.id
              
    }

    
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(id)
  
}

    enum CodingKeys: String, CodingKey {
      
      case id
      
    }

    public func encode(to encoder: Encoder) throws {
      var container = encoder.container(keyedBy: CodingKeys.self)
      let codecHelper = CodecHelper<CodingKeys>()
      
      
      try codecHelper.encode(id, forKey: .id, container: &container)
      
      
    }

  }

  public struct Data: Decodable, Sendable {




public struct Adventure: Decodable, Sendable ,Hashable, Equatable, Identifiable {
  


public var 
id: UUID



public var 
name: String



public var 
brief: String?



public var 
intro: String?



public var 
types: [AdventureType]



public var 
image: String?



public var 
dayCount: Int



public var 
visibility: AdventureVisibility



public var 
ownerId: String



public var 
creatorId: String



public var 
sourceAdventureId: UUID?



public var 
createdAt: Timestamp



public var 
updatedAt: Timestamp



public var 
progressStatus: ProgressStatus



public var 
lifecycleStatus: AdventureLifecycleStatus





public struct RouteRoutes: Decodable, Sendable ,Hashable, Equatable, Identifiable {
  


public var 
id: UUID



public var 
name: String



public var 
brief: String?



public var 
intro: String?



public var 
day: Int



public var 
sortOrder: Int



public var 
defaultTransportType: TransportType


  
  public var routeRoutesKey: RouteKey {
    return RouteKey(
      
      id: id
    )
  }

  
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(id)
  
}
public static func == (lhs: RouteRoutes, rhs: RouteRoutes) -> Bool {
    
    return lhs.id == rhs.id 
        
  }

  

  
  enum CodingKeys: String, CodingKey {
    
    case id
    
    case name
    
    case brief
    
    case intro
    
    case day
    
    case sortOrder
    
    case defaultTransportType
    
  }

  public init(from decoder: any Decoder) throws {
    var container = try decoder.container(keyedBy: CodingKeys.self)
    let codecHelper = CodecHelper<CodingKeys>()

    
    
    self.id = try codecHelper.decode(UUID.self, forKey: .id, container: &container)
    
    
    
    self.name = try codecHelper.decode(String.self, forKey: .name, container: &container)
    
    
    
    self.brief = try codecHelper.decode(String?.self, forKey: .brief, container: &container)
    
    
    
    self.intro = try codecHelper.decode(String?.self, forKey: .intro, container: &container)
    
    
    
    self.day = try codecHelper.decode(Int.self, forKey: .day, container: &container)
    
    
    
    self.sortOrder = try codecHelper.decode(Int.self, forKey: .sortOrder, container: &container)
    
    
    
    self.defaultTransportType = try codecHelper.decode(TransportType.self, forKey: .defaultTransportType, container: &container)
    
    
  }
}
public var 
routes: [RouteRoutes]





public struct NoteNotes: Decodable, Sendable ,Hashable, Equatable, Identifiable {
  


public var 
id: UUID



public var 
adventureId: UUID



public var 
sortOrder: Int



public var 
icon: String



public var 
body: String


  
  public var noteNotesKey: NoteKey {
    return NoteKey(
      
      id: id
    )
  }

  
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(id)
  
}
public static func == (lhs: NoteNotes, rhs: NoteNotes) -> Bool {
    
    return lhs.id == rhs.id 
        
  }

  

  
  enum CodingKeys: String, CodingKey {
    
    case id
    
    case adventureId
    
    case sortOrder
    
    case icon
    
    case body
    
  }

  public init(from decoder: any Decoder) throws {
    var container = try decoder.container(keyedBy: CodingKeys.self)
    let codecHelper = CodecHelper<CodingKeys>()

    
    
    self.id = try codecHelper.decode(UUID.self, forKey: .id, container: &container)
    
    
    
    self.adventureId = try codecHelper.decode(UUID.self, forKey: .adventureId, container: &container)
    
    
    
    self.sortOrder = try codecHelper.decode(Int.self, forKey: .sortOrder, container: &container)
    
    
    
    self.icon = try codecHelper.decode(String.self, forKey: .icon, container: &container)
    
    
    
    self.body = try codecHelper.decode(String.self, forKey: .body, container: &container)
    
    
  }
}
public var 
notes: [NoteNotes]


  
  public var adventureKey: AdventureKey {
    return AdventureKey(
      
      id: id
    )
  }

  
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(id)
  
}
public static func == (lhs: Adventure, rhs: Adventure) -> Bool {
    
    return lhs.id == rhs.id 
        
  }

  

  
  enum CodingKeys: String, CodingKey {
    
    case id
    
    case name
    
    case brief
    
    case intro
    
    case types
    
    case image
    
    case dayCount
    
    case visibility
    
    case ownerId
    
    case creatorId
    
    case sourceAdventureId
    
    case createdAt
    
    case updatedAt
    
    case progressStatus
    
    case lifecycleStatus
    
    case routes
    
    case notes
    
  }

  public init(from decoder: any Decoder) throws {
    var container = try decoder.container(keyedBy: CodingKeys.self)
    let codecHelper = CodecHelper<CodingKeys>()

    
    
    self.id = try codecHelper.decode(UUID.self, forKey: .id, container: &container)
    
    
    
    self.name = try codecHelper.decode(String.self, forKey: .name, container: &container)
    
    
    
    self.brief = try codecHelper.decode(String?.self, forKey: .brief, container: &container)
    
    
    
    self.intro = try codecHelper.decode(String?.self, forKey: .intro, container: &container)
    
    
    self.types = try codecHelper.decode([AdventureType].self, forKey: .types, container: &container)
    
    
    
    self.image = try codecHelper.decode(String?.self, forKey: .image, container: &container)
    
    
    
    self.dayCount = try codecHelper.decode(Int.self, forKey: .dayCount, container: &container)
    
    
    
    self.visibility = try codecHelper.decode(AdventureVisibility.self, forKey: .visibility, container: &container)
    
    
    
    self.ownerId = try codecHelper.decode(String.self, forKey: .ownerId, container: &container)
    
    
    
    self.creatorId = try codecHelper.decode(String.self, forKey: .creatorId, container: &container)
    
    
    
    self.sourceAdventureId = try codecHelper.decode(UUID?.self, forKey: .sourceAdventureId, container: &container)
    
    
    
    self.createdAt = try codecHelper.decode(Timestamp.self, forKey: .createdAt, container: &container)
    
    
    
    self.updatedAt = try codecHelper.decode(Timestamp.self, forKey: .updatedAt, container: &container)
    
    
    
    self.progressStatus = try codecHelper.decode(ProgressStatus.self, forKey: .progressStatus, container: &container)
    
    
    
    self.lifecycleStatus = try codecHelper.decode(AdventureLifecycleStatus.self, forKey: .lifecycleStatus, container: &container)
    
    
    self.routes = try codecHelper.decode([RouteRoutes].self, forKey: .routes, container: &container)
    
    
    self.notes = try codecHelper.decode([NoteNotes].self, forKey: .notes, container: &container)
    
    
  }
}
public var 
adventure: Adventure?



public var 
routeStats: [AnyValue]?

  }

  public func ref(
        
id: UUID

        ) -> QueryRefObservation<GetMyAdventureOverviewQuery.Data,GetMyAdventureOverviewQuery.Variables>  {
        var variables = GetMyAdventureOverviewQuery.Variables(id:id)
        

        let ref = dataConnect.query(name: "GetMyAdventureOverview", variables: variables, resultsDataType:GetMyAdventureOverviewQuery.Data.self, publisher: .observableMacro)
        return ref as! QueryRefObservation<GetMyAdventureOverviewQuery.Data,GetMyAdventureOverviewQuery.Variables>
   }

  @MainActor
   public func execute( fetchPolicy: QueryFetchPolicy = .preferCache,  
        
id: UUID

        ) async throws -> OperationResult<GetMyAdventureOverviewQuery.Data> {
        var variables = GetMyAdventureOverviewQuery.Variables(id:id)
        

        let ref = dataConnect.query(name: "GetMyAdventureOverview", variables: variables, resultsDataType:GetMyAdventureOverviewQuery.Data.self, publisher: .observableMacro)
        
        let refCast = ref as! QueryRefObservation<GetMyAdventureOverviewQuery.Data,GetMyAdventureOverviewQuery.Variables>
        return try await refCast.execute(fetchPolicy: fetchPolicy)
        
   }
}






public class GetMyRouteDetailQuery{

  let dataConnect: DataConnect

  init(dataConnect: DataConnect) {
    self.dataConnect = dataConnect
  }

  public static let OperationName = "GetMyRouteDetail"

  public typealias Ref = QueryRefObservation<GetMyRouteDetailQuery.Data,GetMyRouteDetailQuery.Variables>

  public struct Variables: OperationVariable {
  
        
        public var
routeId: UUID


    
    
    
    public init (
        
routeId: UUID

        
        ) {
        self.routeId = routeId
        

        
    }

    public static func == (lhs: Variables, rhs: Variables) -> Bool {
      
        return lhs.routeId == rhs.routeId
              
    }

    
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(routeId)
  
}

    enum CodingKeys: String, CodingKey {
      
      case routeId
      
    }

    public func encode(to encoder: Encoder) throws {
      var container = encoder.container(keyedBy: CodingKeys.self)
      let codecHelper = CodecHelper<CodingKeys>()
      
      
      try codecHelper.encode(routeId, forKey: .routeId, container: &container)
      
      
    }

  }

  public struct Data: Decodable, Sendable {




public struct Route: Decodable, Sendable ,Hashable, Equatable, Identifiable {
  


public var 
id: UUID



public var 
name: String



public var 
brief: String?



public var 
intro: String?



public var 
day: Int



public var 
sortOrder: Int



public var 
defaultTransportType: TransportType





public struct Adventure: Decodable, Sendable ,Hashable, Equatable, Identifiable {
  


public var 
id: UUID



public var 
name: String



public var 
ownerId: String


  
  public var adventureKey: AdventureKey {
    return AdventureKey(
      
      id: id
    )
  }

  
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(id)
  
}
public static func == (lhs: Adventure, rhs: Adventure) -> Bool {
    
    return lhs.id == rhs.id 
        
  }

  

  
  enum CodingKeys: String, CodingKey {
    
    case id
    
    case name
    
    case ownerId
    
  }

  public init(from decoder: any Decoder) throws {
    var container = try decoder.container(keyedBy: CodingKeys.self)
    let codecHelper = CodecHelper<CodingKeys>()

    
    
    self.id = try codecHelper.decode(UUID.self, forKey: .id, container: &container)
    
    
    
    self.name = try codecHelper.decode(String.self, forKey: .name, container: &container)
    
    
    
    self.ownerId = try codecHelper.decode(String.self, forKey: .ownerId, container: &container)
    
    
  }
}
public var 
adventure: Adventure





public struct RouteWaypointWaypoints: Decodable, Sendable ,Hashable, Equatable, Identifiable {
  


public var 
id: UUID



public var 
routeId: UUID



public var 
applePlaceId: String



public var 
displayName: String?



public var 
icon: String



public var 
intro: String?



public var 
startTime: String?



public var 
endTime: String?



public var 
checkInRadius: Double



public var 
sortOrder: Int



public var 
isChecked: Bool



public var 
checkedAt: Timestamp?



public var 
checkInOperationId: UUID?


  
  public var routeWaypointWaypointsKey: RouteWaypointKey {
    return RouteWaypointKey(
      
      id: id
    )
  }

  
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(id)
  
}
public static func == (lhs: RouteWaypointWaypoints, rhs: RouteWaypointWaypoints) -> Bool {
    
    return lhs.id == rhs.id 
        
  }

  

  
  enum CodingKeys: String, CodingKey {
    
    case id
    
    case routeId
    
    case applePlaceId
    
    case displayName
    
    case icon
    
    case intro
    
    case startTime
    
    case endTime
    
    case checkInRadius
    
    case sortOrder
    
    case isChecked
    
    case checkedAt
    
    case checkInOperationId
    
  }

  public init(from decoder: any Decoder) throws {
    var container = try decoder.container(keyedBy: CodingKeys.self)
    let codecHelper = CodecHelper<CodingKeys>()

    
    
    self.id = try codecHelper.decode(UUID.self, forKey: .id, container: &container)
    
    
    
    self.routeId = try codecHelper.decode(UUID.self, forKey: .routeId, container: &container)
    
    
    
    self.applePlaceId = try codecHelper.decode(String.self, forKey: .applePlaceId, container: &container)
    
    
    
    self.displayName = try codecHelper.decode(String?.self, forKey: .displayName, container: &container)
    
    
    
    self.icon = try codecHelper.decode(String.self, forKey: .icon, container: &container)
    
    
    
    self.intro = try codecHelper.decode(String?.self, forKey: .intro, container: &container)
    
    
    
    self.startTime = try codecHelper.decode(String?.self, forKey: .startTime, container: &container)
    
    
    
    self.endTime = try codecHelper.decode(String?.self, forKey: .endTime, container: &container)
    
    
    
    self.checkInRadius = try codecHelper.decode(Double.self, forKey: .checkInRadius, container: &container)
    
    
    
    self.sortOrder = try codecHelper.decode(Int.self, forKey: .sortOrder, container: &container)
    
    
    
    self.isChecked = try codecHelper.decode(Bool.self, forKey: .isChecked, container: &container)
    
    
    
    self.checkedAt = try codecHelper.decode(Timestamp?.self, forKey: .checkedAt, container: &container)
    
    
    
    self.checkInOperationId = try codecHelper.decode(UUID?.self, forKey: .checkInOperationId, container: &container)
    
    
  }
}
public var 
waypoints: [RouteWaypointWaypoints]





public struct PointLegPointLegs: Decodable, Sendable ,Hashable, Equatable, Identifiable {
  


public var 
id: UUID



public var 
routeId: UUID



public var 
startingRouteWaypointId: UUID



public var 
endingRouteWaypointId: UUID



public var 
transportType: TransportType



public var 
sortOrder: Int



public var 
expectedTravelTime: Int?



public var 
distance: Int?


  
  public var pointLegPointLegsKey: PointLegKey {
    return PointLegKey(
      
      id: id
    )
  }

  
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(id)
  
}
public static func == (lhs: PointLegPointLegs, rhs: PointLegPointLegs) -> Bool {
    
    return lhs.id == rhs.id 
        
  }

  

  
  enum CodingKeys: String, CodingKey {
    
    case id
    
    case routeId
    
    case startingRouteWaypointId
    
    case endingRouteWaypointId
    
    case transportType
    
    case sortOrder
    
    case expectedTravelTime
    
    case distance
    
  }

  public init(from decoder: any Decoder) throws {
    var container = try decoder.container(keyedBy: CodingKeys.self)
    let codecHelper = CodecHelper<CodingKeys>()

    
    
    self.id = try codecHelper.decode(UUID.self, forKey: .id, container: &container)
    
    
    
    self.routeId = try codecHelper.decode(UUID.self, forKey: .routeId, container: &container)
    
    
    
    self.startingRouteWaypointId = try codecHelper.decode(UUID.self, forKey: .startingRouteWaypointId, container: &container)
    
    
    
    self.endingRouteWaypointId = try codecHelper.decode(UUID.self, forKey: .endingRouteWaypointId, container: &container)
    
    
    
    self.transportType = try codecHelper.decode(TransportType.self, forKey: .transportType, container: &container)
    
    
    
    self.sortOrder = try codecHelper.decode(Int.self, forKey: .sortOrder, container: &container)
    
    
    
    self.expectedTravelTime = try codecHelper.decode(Int?.self, forKey: .expectedTravelTime, container: &container)
    
    
    
    self.distance = try codecHelper.decode(Int?.self, forKey: .distance, container: &container)
    
    
  }
}
public var 
pointLegs: [PointLegPointLegs]


  
  public var routeKey: RouteKey {
    return RouteKey(
      
      id: id
    )
  }

  
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(id)
  
}
public static func == (lhs: Route, rhs: Route) -> Bool {
    
    return lhs.id == rhs.id 
        
  }

  

  
  enum CodingKeys: String, CodingKey {
    
    case id
    
    case name
    
    case brief
    
    case intro
    
    case day
    
    case sortOrder
    
    case defaultTransportType
    
    case adventure
    
    case waypoints
    
    case pointLegs
    
  }

  public init(from decoder: any Decoder) throws {
    var container = try decoder.container(keyedBy: CodingKeys.self)
    let codecHelper = CodecHelper<CodingKeys>()

    
    
    self.id = try codecHelper.decode(UUID.self, forKey: .id, container: &container)
    
    
    
    self.name = try codecHelper.decode(String.self, forKey: .name, container: &container)
    
    
    
    self.brief = try codecHelper.decode(String?.self, forKey: .brief, container: &container)
    
    
    
    self.intro = try codecHelper.decode(String?.self, forKey: .intro, container: &container)
    
    
    
    self.day = try codecHelper.decode(Int.self, forKey: .day, container: &container)
    
    
    
    self.sortOrder = try codecHelper.decode(Int.self, forKey: .sortOrder, container: &container)
    
    
    
    self.defaultTransportType = try codecHelper.decode(TransportType.self, forKey: .defaultTransportType, container: &container)
    
    
    
    self.adventure = try codecHelper.decode(Adventure.self, forKey: .adventure, container: &container)
    
    
    self.waypoints = try codecHelper.decode([RouteWaypointWaypoints].self, forKey: .waypoints, container: &container)
    
    
    self.pointLegs = try codecHelper.decode([PointLegPointLegs].self, forKey: .pointLegs, container: &container)
    
    
  }
}
public var 
route: Route?



public var 
routeStats: [AnyValue]?



public var 
waypointClueStats: [AnyValue]?

  }

  public func ref(
        
routeId: UUID

        ) -> QueryRefObservation<GetMyRouteDetailQuery.Data,GetMyRouteDetailQuery.Variables>  {
        var variables = GetMyRouteDetailQuery.Variables(routeId:routeId)
        

        let ref = dataConnect.query(name: "GetMyRouteDetail", variables: variables, resultsDataType:GetMyRouteDetailQuery.Data.self, publisher: .observableMacro)
        return ref as! QueryRefObservation<GetMyRouteDetailQuery.Data,GetMyRouteDetailQuery.Variables>
   }

  @MainActor
   public func execute( fetchPolicy: QueryFetchPolicy = .preferCache,  
        
routeId: UUID

        ) async throws -> OperationResult<GetMyRouteDetailQuery.Data> {
        var variables = GetMyRouteDetailQuery.Variables(routeId:routeId)
        

        let ref = dataConnect.query(name: "GetMyRouteDetail", variables: variables, resultsDataType:GetMyRouteDetailQuery.Data.self, publisher: .observableMacro)
        
        let refCast = ref as! QueryRefObservation<GetMyRouteDetailQuery.Data,GetMyRouteDetailQuery.Variables>
        return try await refCast.execute(fetchPolicy: fetchPolicy)
        
   }
}






public class GetMyWaypointDetailQuery{

  let dataConnect: DataConnect

  init(dataConnect: DataConnect) {
    self.dataConnect = dataConnect
  }

  public static let OperationName = "GetMyWaypointDetail"

  public typealias Ref = QueryRefObservation<GetMyWaypointDetailQuery.Data,GetMyWaypointDetailQuery.Variables>

  public struct Variables: OperationVariable {
  
        
        public var
waypointId: UUID


    
    
    
    public init (
        
waypointId: UUID

        
        ) {
        self.waypointId = waypointId
        

        
    }

    public static func == (lhs: Variables, rhs: Variables) -> Bool {
      
        return lhs.waypointId == rhs.waypointId
              
    }

    
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(waypointId)
  
}

    enum CodingKeys: String, CodingKey {
      
      case waypointId
      
    }

    public func encode(to encoder: Encoder) throws {
      var container = encoder.container(keyedBy: CodingKeys.self)
      let codecHelper = CodecHelper<CodingKeys>()
      
      
      try codecHelper.encode(waypointId, forKey: .waypointId, container: &container)
      
      
    }

  }

  public struct Data: Decodable, Sendable {




public struct RouteWaypointWaypoint: Decodable, Sendable ,Hashable, Equatable, Identifiable {
  


public var 
id: UUID



public var 
routeId: UUID



public var 
applePlaceId: String



public var 
displayName: String?



public var 
icon: String



public var 
intro: String?



public var 
startTime: String?



public var 
endTime: String?



public var 
checkInRadius: Double



public var 
sortOrder: Int



public var 
isChecked: Bool



public var 
checkedAt: Timestamp?



public var 
checkInOperationId: UUID?





public struct Route: Decodable, Sendable ,Hashable, Equatable, Identifiable {
  


public var 
id: UUID



public var 
name: String



public var 
day: Int





public struct Adventure: Decodable, Sendable ,Hashable, Equatable, Identifiable {
  


public var 
id: UUID



public var 
name: String



public var 
ownerId: String


  
  public var adventureKey: AdventureKey {
    return AdventureKey(
      
      id: id
    )
  }

  
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(id)
  
}
public static func == (lhs: Adventure, rhs: Adventure) -> Bool {
    
    return lhs.id == rhs.id 
        
  }

  

  
  enum CodingKeys: String, CodingKey {
    
    case id
    
    case name
    
    case ownerId
    
  }

  public init(from decoder: any Decoder) throws {
    var container = try decoder.container(keyedBy: CodingKeys.self)
    let codecHelper = CodecHelper<CodingKeys>()

    
    
    self.id = try codecHelper.decode(UUID.self, forKey: .id, container: &container)
    
    
    
    self.name = try codecHelper.decode(String.self, forKey: .name, container: &container)
    
    
    
    self.ownerId = try codecHelper.decode(String.self, forKey: .ownerId, container: &container)
    
    
  }
}
public var 
adventure: Adventure


  
  public var routeKey: RouteKey {
    return RouteKey(
      
      id: id
    )
  }

  
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(id)
  
}
public static func == (lhs: Route, rhs: Route) -> Bool {
    
    return lhs.id == rhs.id 
        
  }

  

  
  enum CodingKeys: String, CodingKey {
    
    case id
    
    case name
    
    case day
    
    case adventure
    
  }

  public init(from decoder: any Decoder) throws {
    var container = try decoder.container(keyedBy: CodingKeys.self)
    let codecHelper = CodecHelper<CodingKeys>()

    
    
    self.id = try codecHelper.decode(UUID.self, forKey: .id, container: &container)
    
    
    
    self.name = try codecHelper.decode(String.self, forKey: .name, container: &container)
    
    
    
    self.day = try codecHelper.decode(Int.self, forKey: .day, container: &container)
    
    
    
    self.adventure = try codecHelper.decode(Adventure.self, forKey: .adventure, container: &container)
    
    
  }
}
public var 
route: Route





public struct ClueClues: Decodable, Sendable ,Hashable, Equatable, Identifiable {
  


public var 
id: UUID



public var 
name: String



public var 
brief: String?



public var 
icon: String



public var 
sortOrder: Int



public var 
isCompleted: Bool


  
  public var clueCluesKey: ClueKey {
    return ClueKey(
      
      id: id
    )
  }

  
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(id)
  
}
public static func == (lhs: ClueClues, rhs: ClueClues) -> Bool {
    
    return lhs.id == rhs.id 
        
  }

  

  
  enum CodingKeys: String, CodingKey {
    
    case id
    
    case name
    
    case brief
    
    case icon
    
    case sortOrder
    
    case isCompleted
    
  }

  public init(from decoder: any Decoder) throws {
    var container = try decoder.container(keyedBy: CodingKeys.self)
    let codecHelper = CodecHelper<CodingKeys>()

    
    
    self.id = try codecHelper.decode(UUID.self, forKey: .id, container: &container)
    
    
    
    self.name = try codecHelper.decode(String.self, forKey: .name, container: &container)
    
    
    
    self.brief = try codecHelper.decode(String?.self, forKey: .brief, container: &container)
    
    
    
    self.icon = try codecHelper.decode(String.self, forKey: .icon, container: &container)
    
    
    
    self.sortOrder = try codecHelper.decode(Int.self, forKey: .sortOrder, container: &container)
    
    
    
    self.isCompleted = try codecHelper.decode(Bool.self, forKey: .isCompleted, container: &container)
    
    
  }
}
public var 
clues: [ClueClues]


  
  public var routeWaypointWaypointKey: RouteWaypointKey {
    return RouteWaypointKey(
      
      id: id
    )
  }

  
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(id)
  
}
public static func == (lhs: RouteWaypointWaypoint, rhs: RouteWaypointWaypoint) -> Bool {
    
    return lhs.id == rhs.id 
        
  }

  

  
  enum CodingKeys: String, CodingKey {
    
    case id
    
    case routeId
    
    case applePlaceId
    
    case displayName
    
    case icon
    
    case intro
    
    case startTime
    
    case endTime
    
    case checkInRadius
    
    case sortOrder
    
    case isChecked
    
    case checkedAt
    
    case checkInOperationId
    
    case route
    
    case clues
    
  }

  public init(from decoder: any Decoder) throws {
    var container = try decoder.container(keyedBy: CodingKeys.self)
    let codecHelper = CodecHelper<CodingKeys>()

    
    
    self.id = try codecHelper.decode(UUID.self, forKey: .id, container: &container)
    
    
    
    self.routeId = try codecHelper.decode(UUID.self, forKey: .routeId, container: &container)
    
    
    
    self.applePlaceId = try codecHelper.decode(String.self, forKey: .applePlaceId, container: &container)
    
    
    
    self.displayName = try codecHelper.decode(String?.self, forKey: .displayName, container: &container)
    
    
    
    self.icon = try codecHelper.decode(String.self, forKey: .icon, container: &container)
    
    
    
    self.intro = try codecHelper.decode(String?.self, forKey: .intro, container: &container)
    
    
    
    self.startTime = try codecHelper.decode(String?.self, forKey: .startTime, container: &container)
    
    
    
    self.endTime = try codecHelper.decode(String?.self, forKey: .endTime, container: &container)
    
    
    
    self.checkInRadius = try codecHelper.decode(Double.self, forKey: .checkInRadius, container: &container)
    
    
    
    self.sortOrder = try codecHelper.decode(Int.self, forKey: .sortOrder, container: &container)
    
    
    
    self.isChecked = try codecHelper.decode(Bool.self, forKey: .isChecked, container: &container)
    
    
    
    self.checkedAt = try codecHelper.decode(Timestamp?.self, forKey: .checkedAt, container: &container)
    
    
    
    self.checkInOperationId = try codecHelper.decode(UUID?.self, forKey: .checkInOperationId, container: &container)
    
    
    
    self.route = try codecHelper.decode(Route.self, forKey: .route, container: &container)
    
    
    self.clues = try codecHelper.decode([ClueClues].self, forKey: .clues, container: &container)
    
    
  }
}
public var 
waypoint: RouteWaypointWaypoint?

  }

  public func ref(
        
waypointId: UUID

        ) -> QueryRefObservation<GetMyWaypointDetailQuery.Data,GetMyWaypointDetailQuery.Variables>  {
        var variables = GetMyWaypointDetailQuery.Variables(waypointId:waypointId)
        

        let ref = dataConnect.query(name: "GetMyWaypointDetail", variables: variables, resultsDataType:GetMyWaypointDetailQuery.Data.self, publisher: .observableMacro)
        return ref as! QueryRefObservation<GetMyWaypointDetailQuery.Data,GetMyWaypointDetailQuery.Variables>
   }

  @MainActor
   public func execute( fetchPolicy: QueryFetchPolicy = .preferCache,  
        
waypointId: UUID

        ) async throws -> OperationResult<GetMyWaypointDetailQuery.Data> {
        var variables = GetMyWaypointDetailQuery.Variables(waypointId:waypointId)
        

        let ref = dataConnect.query(name: "GetMyWaypointDetail", variables: variables, resultsDataType:GetMyWaypointDetailQuery.Data.self, publisher: .observableMacro)
        
        let refCast = ref as! QueryRefObservation<GetMyWaypointDetailQuery.Data,GetMyWaypointDetailQuery.Variables>
        return try await refCast.execute(fetchPolicy: fetchPolicy)
        
   }
}






public class GetMyClueDetailQuery{

  let dataConnect: DataConnect

  init(dataConnect: DataConnect) {
    self.dataConnect = dataConnect
  }

  public static let OperationName = "GetMyClueDetail"

  public typealias Ref = QueryRefObservation<GetMyClueDetailQuery.Data,GetMyClueDetailQuery.Variables>

  public struct Variables: OperationVariable {
  
        
        public var
clueId: UUID


    
    
    
    public init (
        
clueId: UUID

        
        ) {
        self.clueId = clueId
        

        
    }

    public static func == (lhs: Variables, rhs: Variables) -> Bool {
      
        return lhs.clueId == rhs.clueId
              
    }

    
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(clueId)
  
}

    enum CodingKeys: String, CodingKey {
      
      case clueId
      
    }

    public func encode(to encoder: Encoder) throws {
      var container = encoder.container(keyedBy: CodingKeys.self)
      let codecHelper = CodecHelper<CodingKeys>()
      
      
      try codecHelper.encode(clueId, forKey: .clueId, container: &container)
      
      
    }

  }

  public struct Data: Decodable, Sendable {




public struct Clue: Decodable, Sendable ,Hashable, Equatable, Identifiable {
  


public var 
id: UUID



public var 
name: String



public var 
brief: String?



public var 
detail: String



public var 
icon: String



public var 
sortOrder: Int



public var 
isCompleted: Bool





public struct RouteWaypoint: Decodable, Sendable ,Hashable, Equatable, Identifiable {
  


public var 
id: UUID



public var 
displayName: String?



public var 
applePlaceId: String





public struct Route: Decodable, Sendable ,Hashable, Equatable, Identifiable {
  


public var 
id: UUID



public var 
name: String



public var 
day: Int





public struct Adventure: Decodable, Sendable ,Hashable, Equatable, Identifiable {
  


public var 
id: UUID



public var 
name: String



public var 
ownerId: String


  
  public var adventureKey: AdventureKey {
    return AdventureKey(
      
      id: id
    )
  }

  
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(id)
  
}
public static func == (lhs: Adventure, rhs: Adventure) -> Bool {
    
    return lhs.id == rhs.id 
        
  }

  

  
  enum CodingKeys: String, CodingKey {
    
    case id
    
    case name
    
    case ownerId
    
  }

  public init(from decoder: any Decoder) throws {
    var container = try decoder.container(keyedBy: CodingKeys.self)
    let codecHelper = CodecHelper<CodingKeys>()

    
    
    self.id = try codecHelper.decode(UUID.self, forKey: .id, container: &container)
    
    
    
    self.name = try codecHelper.decode(String.self, forKey: .name, container: &container)
    
    
    
    self.ownerId = try codecHelper.decode(String.self, forKey: .ownerId, container: &container)
    
    
  }
}
public var 
adventure: Adventure


  
  public var routeKey: RouteKey {
    return RouteKey(
      
      id: id
    )
  }

  
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(id)
  
}
public static func == (lhs: Route, rhs: Route) -> Bool {
    
    return lhs.id == rhs.id 
        
  }

  

  
  enum CodingKeys: String, CodingKey {
    
    case id
    
    case name
    
    case day
    
    case adventure
    
  }

  public init(from decoder: any Decoder) throws {
    var container = try decoder.container(keyedBy: CodingKeys.self)
    let codecHelper = CodecHelper<CodingKeys>()

    
    
    self.id = try codecHelper.decode(UUID.self, forKey: .id, container: &container)
    
    
    
    self.name = try codecHelper.decode(String.self, forKey: .name, container: &container)
    
    
    
    self.day = try codecHelper.decode(Int.self, forKey: .day, container: &container)
    
    
    
    self.adventure = try codecHelper.decode(Adventure.self, forKey: .adventure, container: &container)
    
    
  }
}
public var 
route: Route


  
  public var routeWaypointKey: RouteWaypointKey {
    return RouteWaypointKey(
      
      id: id
    )
  }

  
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(id)
  
}
public static func == (lhs: RouteWaypoint, rhs: RouteWaypoint) -> Bool {
    
    return lhs.id == rhs.id 
        
  }

  

  
  enum CodingKeys: String, CodingKey {
    
    case id
    
    case displayName
    
    case applePlaceId
    
    case route
    
  }

  public init(from decoder: any Decoder) throws {
    var container = try decoder.container(keyedBy: CodingKeys.self)
    let codecHelper = CodecHelper<CodingKeys>()

    
    
    self.id = try codecHelper.decode(UUID.self, forKey: .id, container: &container)
    
    
    
    self.displayName = try codecHelper.decode(String?.self, forKey: .displayName, container: &container)
    
    
    
    self.applePlaceId = try codecHelper.decode(String.self, forKey: .applePlaceId, container: &container)
    
    
    
    self.route = try codecHelper.decode(Route.self, forKey: .route, container: &container)
    
    
  }
}
public var 
routeWaypoint: RouteWaypoint





public struct ClueLocationConditionLocationConditions: Decodable, Sendable ,Hashable, Equatable, Identifiable {
  


public var 
id: UUID



public var 
clueId: UUID



public var 
latitude: Double



public var 
longitude: Double



public var 
radius: Double



public var 
guide: String



public var 
isCompleted: Bool


  
  public var clueLocationConditionLocationConditionsKey: ClueLocationConditionKey {
    return ClueLocationConditionKey(
      
      id: id
    )
  }

  
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(id)
  
}
public static func == (lhs: ClueLocationConditionLocationConditions, rhs: ClueLocationConditionLocationConditions) -> Bool {
    
    return lhs.id == rhs.id 
        
  }

  

  
  enum CodingKeys: String, CodingKey {
    
    case id
    
    case clueId
    
    case latitude
    
    case longitude
    
    case radius
    
    case guide
    
    case isCompleted
    
  }

  public init(from decoder: any Decoder) throws {
    var container = try decoder.container(keyedBy: CodingKeys.self)
    let codecHelper = CodecHelper<CodingKeys>()

    
    
    self.id = try codecHelper.decode(UUID.self, forKey: .id, container: &container)
    
    
    
    self.clueId = try codecHelper.decode(UUID.self, forKey: .clueId, container: &container)
    
    
    
    self.latitude = try codecHelper.decode(Double.self, forKey: .latitude, container: &container)
    
    
    
    self.longitude = try codecHelper.decode(Double.self, forKey: .longitude, container: &container)
    
    
    
    self.radius = try codecHelper.decode(Double.self, forKey: .radius, container: &container)
    
    
    
    self.guide = try codecHelper.decode(String.self, forKey: .guide, container: &container)
    
    
    
    self.isCompleted = try codecHelper.decode(Bool.self, forKey: .isCompleted, container: &container)
    
    
  }
}
public var 
locationConditions: ClueLocationConditionLocationConditions?





public struct CluePhotoConditionPhotoConditions: Decodable, Sendable ,Hashable, Equatable, Identifiable {
  


public var 
id: UUID



public var 
clueId: UUID



public var 
name: String



public var 
referenceImagePath: String



public var 
threshold: Double



public var 
isCompleted: Bool


  
  public var cluePhotoConditionPhotoConditionsKey: CluePhotoConditionKey {
    return CluePhotoConditionKey(
      
      id: id
    )
  }

  
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(id)
  
}
public static func == (lhs: CluePhotoConditionPhotoConditions, rhs: CluePhotoConditionPhotoConditions) -> Bool {
    
    return lhs.id == rhs.id 
        
  }

  

  
  enum CodingKeys: String, CodingKey {
    
    case id
    
    case clueId
    
    case name
    
    case referenceImagePath
    
    case threshold
    
    case isCompleted
    
  }

  public init(from decoder: any Decoder) throws {
    var container = try decoder.container(keyedBy: CodingKeys.self)
    let codecHelper = CodecHelper<CodingKeys>()

    
    
    self.id = try codecHelper.decode(UUID.self, forKey: .id, container: &container)
    
    
    
    self.clueId = try codecHelper.decode(UUID.self, forKey: .clueId, container: &container)
    
    
    
    self.name = try codecHelper.decode(String.self, forKey: .name, container: &container)
    
    
    
    self.referenceImagePath = try codecHelper.decode(String.self, forKey: .referenceImagePath, container: &container)
    
    
    
    self.threshold = try codecHelper.decode(Double.self, forKey: .threshold, container: &container)
    
    
    
    self.isCompleted = try codecHelper.decode(Bool.self, forKey: .isCompleted, container: &container)
    
    
  }
}
public var 
photoConditions: CluePhotoConditionPhotoConditions?





public struct ClueQuestionConditionQuestionConditions: Decodable, Sendable ,Hashable, Equatable, Identifiable {
  


public var 
id: UUID



public var 
clueId: UUID



public var 
question: String



public var 
answer: String



public var 
response: String?



public var 
hint: String



public var 
isCompleted: Bool


  
  public var clueQuestionConditionQuestionConditionsKey: ClueQuestionConditionKey {
    return ClueQuestionConditionKey(
      
      id: id
    )
  }

  
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(id)
  
}
public static func == (lhs: ClueQuestionConditionQuestionConditions, rhs: ClueQuestionConditionQuestionConditions) -> Bool {
    
    return lhs.id == rhs.id 
        
  }

  

  
  enum CodingKeys: String, CodingKey {
    
    case id
    
    case clueId
    
    case question
    
    case answer
    
    case response
    
    case hint
    
    case isCompleted
    
  }

  public init(from decoder: any Decoder) throws {
    var container = try decoder.container(keyedBy: CodingKeys.self)
    let codecHelper = CodecHelper<CodingKeys>()

    
    
    self.id = try codecHelper.decode(UUID.self, forKey: .id, container: &container)
    
    
    
    self.clueId = try codecHelper.decode(UUID.self, forKey: .clueId, container: &container)
    
    
    
    self.question = try codecHelper.decode(String.self, forKey: .question, container: &container)
    
    
    
    self.answer = try codecHelper.decode(String.self, forKey: .answer, container: &container)
    
    
    
    self.response = try codecHelper.decode(String?.self, forKey: .response, container: &container)
    
    
    
    self.hint = try codecHelper.decode(String.self, forKey: .hint, container: &container)
    
    
    
    self.isCompleted = try codecHelper.decode(Bool.self, forKey: .isCompleted, container: &container)
    
    
  }
}
public var 
questionConditions: ClueQuestionConditionQuestionConditions?


  
  public var clueKey: ClueKey {
    return ClueKey(
      
      id: id
    )
  }

  
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(id)
  
}
public static func == (lhs: Clue, rhs: Clue) -> Bool {
    
    return lhs.id == rhs.id 
        
  }

  

  
  enum CodingKeys: String, CodingKey {
    
    case id
    
    case name
    
    case brief
    
    case detail
    
    case icon
    
    case sortOrder
    
    case isCompleted
    
    case routeWaypoint
    
    case locationConditions
    
    case photoConditions
    
    case questionConditions
    
  }

  public init(from decoder: any Decoder) throws {
    var container = try decoder.container(keyedBy: CodingKeys.self)
    let codecHelper = CodecHelper<CodingKeys>()

    
    
    self.id = try codecHelper.decode(UUID.self, forKey: .id, container: &container)
    
    
    
    self.name = try codecHelper.decode(String.self, forKey: .name, container: &container)
    
    
    
    self.brief = try codecHelper.decode(String?.self, forKey: .brief, container: &container)
    
    
    
    self.detail = try codecHelper.decode(String.self, forKey: .detail, container: &container)
    
    
    
    self.icon = try codecHelper.decode(String.self, forKey: .icon, container: &container)
    
    
    
    self.sortOrder = try codecHelper.decode(Int.self, forKey: .sortOrder, container: &container)
    
    
    
    self.isCompleted = try codecHelper.decode(Bool.self, forKey: .isCompleted, container: &container)
    
    
    
    self.routeWaypoint = try codecHelper.decode(RouteWaypoint.self, forKey: .routeWaypoint, container: &container)
    
    
    
    self.locationConditions = try codecHelper.decode(ClueLocationConditionLocationConditions?.self, forKey: .locationConditions, container: &container)
    
    
    
    self.photoConditions = try codecHelper.decode(CluePhotoConditionPhotoConditions?.self, forKey: .photoConditions, container: &container)
    
    
    
    self.questionConditions = try codecHelper.decode(ClueQuestionConditionQuestionConditions?.self, forKey: .questionConditions, container: &container)
    
    
  }
}
public var 
clue: Clue?

  }

  public func ref(
        
clueId: UUID

        ) -> QueryRefObservation<GetMyClueDetailQuery.Data,GetMyClueDetailQuery.Variables>  {
        var variables = GetMyClueDetailQuery.Variables(clueId:clueId)
        

        let ref = dataConnect.query(name: "GetMyClueDetail", variables: variables, resultsDataType:GetMyClueDetailQuery.Data.self, publisher: .observableMacro)
        return ref as! QueryRefObservation<GetMyClueDetailQuery.Data,GetMyClueDetailQuery.Variables>
   }

  @MainActor
   public func execute( fetchPolicy: QueryFetchPolicy = .preferCache,  
        
clueId: UUID

        ) async throws -> OperationResult<GetMyClueDetailQuery.Data> {
        var variables = GetMyClueDetailQuery.Variables(clueId:clueId)
        

        let ref = dataConnect.query(name: "GetMyClueDetail", variables: variables, resultsDataType:GetMyClueDetailQuery.Data.self, publisher: .observableMacro)
        
        let refCast = ref as! QueryRefObservation<GetMyClueDetailQuery.Data,GetMyClueDetailQuery.Variables>
        return try await refCast.execute(fetchPolicy: fetchPolicy)
        
   }
}






public class GetPublicAdventureOverviewQuery{

  let dataConnect: DataConnect

  init(dataConnect: DataConnect) {
    self.dataConnect = dataConnect
  }

  public static let OperationName = "GetPublicAdventureOverview"

  public typealias Ref = QueryRefObservation<GetPublicAdventureOverviewQuery.Data,GetPublicAdventureOverviewQuery.Variables>

  public struct Variables: OperationVariable {
  
        
        public var
id: UUID


    
    
    
    public init (
        
id: UUID

        
        ) {
        self.id = id
        

        
    }

    public static func == (lhs: Variables, rhs: Variables) -> Bool {
      
        return lhs.id == rhs.id
              
    }

    
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(id)
  
}

    enum CodingKeys: String, CodingKey {
      
      case id
      
    }

    public func encode(to encoder: Encoder) throws {
      var container = encoder.container(keyedBy: CodingKeys.self)
      let codecHelper = CodecHelper<CodingKeys>()
      
      
      try codecHelper.encode(id, forKey: .id, container: &container)
      
      
    }

  }

  public struct Data: Decodable, Sendable {




public struct Adventure: Decodable, Sendable ,Hashable, Equatable, Identifiable {
  


public var 
id: UUID



public var 
ownerId: String



public var 
creatorId: String



public var 
name: String



public var 
brief: String?



public var 
intro: String?



public var 
types: [AdventureType]



public var 
image: String?



public var 
dayCount: Int



public var 
createdAt: Timestamp





public struct User: Decodable, Sendable  {
  


public var 
username: String



public var 
nickname: String



public var 
avatarUrl: String?



public var 
motto: String?



public var 
intro: String?


  

  
  enum CodingKeys: String, CodingKey {
    
    case username
    
    case nickname
    
    case avatarUrl
    
    case motto
    
    case intro
    
  }

  public init(from decoder: any Decoder) throws {
    var container = try decoder.container(keyedBy: CodingKeys.self)
    let codecHelper = CodecHelper<CodingKeys>()

    
    
    self.username = try codecHelper.decode(String.self, forKey: .username, container: &container)
    
    
    
    self.nickname = try codecHelper.decode(String.self, forKey: .nickname, container: &container)
    
    
    
    self.avatarUrl = try codecHelper.decode(String?.self, forKey: .avatarUrl, container: &container)
    
    
    
    self.motto = try codecHelper.decode(String?.self, forKey: .motto, container: &container)
    
    
    
    self.intro = try codecHelper.decode(String?.self, forKey: .intro, container: &container)
    
    
  }
}
public var 
creator: User





public struct RoutePublicRoutes: Decodable, Sendable ,Hashable, Equatable, Identifiable {
  


public var 
id: UUID



public var 
name: String



public var 
brief: String?



public var 
intro: String?



public var 
day: Int



public var 
sortOrder: Int



public var 
defaultTransportType: TransportType


  
  public var routePublicRoutesKey: RouteKey {
    return RouteKey(
      
      id: id
    )
  }

  
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(id)
  
}
public static func == (lhs: RoutePublicRoutes, rhs: RoutePublicRoutes) -> Bool {
    
    return lhs.id == rhs.id 
        
  }

  

  
  enum CodingKeys: String, CodingKey {
    
    case id
    
    case name
    
    case brief
    
    case intro
    
    case day
    
    case sortOrder
    
    case defaultTransportType
    
  }

  public init(from decoder: any Decoder) throws {
    var container = try decoder.container(keyedBy: CodingKeys.self)
    let codecHelper = CodecHelper<CodingKeys>()

    
    
    self.id = try codecHelper.decode(UUID.self, forKey: .id, container: &container)
    
    
    
    self.name = try codecHelper.decode(String.self, forKey: .name, container: &container)
    
    
    
    self.brief = try codecHelper.decode(String?.self, forKey: .brief, container: &container)
    
    
    
    self.intro = try codecHelper.decode(String?.self, forKey: .intro, container: &container)
    
    
    
    self.day = try codecHelper.decode(Int.self, forKey: .day, container: &container)
    
    
    
    self.sortOrder = try codecHelper.decode(Int.self, forKey: .sortOrder, container: &container)
    
    
    
    self.defaultTransportType = try codecHelper.decode(TransportType.self, forKey: .defaultTransportType, container: &container)
    
    
  }
}
public var 
publicRoutes: [RoutePublicRoutes]





public struct NotePublicNotes: Decodable, Sendable ,Hashable, Equatable, Identifiable {
  


public var 
id: UUID



public var 
adventureId: UUID



public var 
sortOrder: Int



public var 
icon: String



public var 
body: String


  
  public var notePublicNotesKey: NoteKey {
    return NoteKey(
      
      id: id
    )
  }

  
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(id)
  
}
public static func == (lhs: NotePublicNotes, rhs: NotePublicNotes) -> Bool {
    
    return lhs.id == rhs.id 
        
  }

  

  
  enum CodingKeys: String, CodingKey {
    
    case id
    
    case adventureId
    
    case sortOrder
    
    case icon
    
    case body
    
  }

  public init(from decoder: any Decoder) throws {
    var container = try decoder.container(keyedBy: CodingKeys.self)
    let codecHelper = CodecHelper<CodingKeys>()

    
    
    self.id = try codecHelper.decode(UUID.self, forKey: .id, container: &container)
    
    
    
    self.adventureId = try codecHelper.decode(UUID.self, forKey: .adventureId, container: &container)
    
    
    
    self.sortOrder = try codecHelper.decode(Int.self, forKey: .sortOrder, container: &container)
    
    
    
    self.icon = try codecHelper.decode(String.self, forKey: .icon, container: &container)
    
    
    
    self.body = try codecHelper.decode(String.self, forKey: .body, container: &container)
    
    
  }
}
public var 
publicNotes: [NotePublicNotes]


  
  public var adventureKey: AdventureKey {
    return AdventureKey(
      
      id: id
    )
  }

  
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(id)
  
}
public static func == (lhs: Adventure, rhs: Adventure) -> Bool {
    
    return lhs.id == rhs.id 
        
  }

  

  
  enum CodingKeys: String, CodingKey {
    
    case id
    
    case ownerId
    
    case creatorId
    
    case name
    
    case brief
    
    case intro
    
    case types
    
    case image
    
    case dayCount
    
    case createdAt
    
    case creator
    
    case publicRoutes
    
    case publicNotes
    
  }

  public init(from decoder: any Decoder) throws {
    var container = try decoder.container(keyedBy: CodingKeys.self)
    let codecHelper = CodecHelper<CodingKeys>()

    
    
    self.id = try codecHelper.decode(UUID.self, forKey: .id, container: &container)
    
    
    
    self.ownerId = try codecHelper.decode(String.self, forKey: .ownerId, container: &container)
    
    
    
    self.creatorId = try codecHelper.decode(String.self, forKey: .creatorId, container: &container)
    
    
    
    self.name = try codecHelper.decode(String.self, forKey: .name, container: &container)
    
    
    
    self.brief = try codecHelper.decode(String?.self, forKey: .brief, container: &container)
    
    
    
    self.intro = try codecHelper.decode(String?.self, forKey: .intro, container: &container)
    
    
    self.types = try codecHelper.decode([AdventureType].self, forKey: .types, container: &container)
    
    
    
    self.image = try codecHelper.decode(String?.self, forKey: .image, container: &container)
    
    
    
    self.dayCount = try codecHelper.decode(Int.self, forKey: .dayCount, container: &container)
    
    
    
    self.createdAt = try codecHelper.decode(Timestamp.self, forKey: .createdAt, container: &container)
    
    
    
    self.creator = try codecHelper.decode(User.self, forKey: .creator, container: &container)
    
    
    self.publicRoutes = try codecHelper.decode([RoutePublicRoutes].self, forKey: .publicRoutes, container: &container)
    
    
    self.publicNotes = try codecHelper.decode([NotePublicNotes].self, forKey: .publicNotes, container: &container)
    
    
  }
}
public var 
adventure: Adventure?



public var 
routeStats: [AnyValue]?

  }

  public func ref(
        
id: UUID

        ) -> QueryRefObservation<GetPublicAdventureOverviewQuery.Data,GetPublicAdventureOverviewQuery.Variables>  {
        var variables = GetPublicAdventureOverviewQuery.Variables(id:id)
        

        let ref = dataConnect.query(name: "GetPublicAdventureOverview", variables: variables, resultsDataType:GetPublicAdventureOverviewQuery.Data.self, publisher: .observableMacro)
        return ref as! QueryRefObservation<GetPublicAdventureOverviewQuery.Data,GetPublicAdventureOverviewQuery.Variables>
   }

  @MainActor
   public func execute( fetchPolicy: QueryFetchPolicy = .preferCache,  
        
id: UUID

        ) async throws -> OperationResult<GetPublicAdventureOverviewQuery.Data> {
        var variables = GetPublicAdventureOverviewQuery.Variables(id:id)
        

        let ref = dataConnect.query(name: "GetPublicAdventureOverview", variables: variables, resultsDataType:GetPublicAdventureOverviewQuery.Data.self, publisher: .observableMacro)
        
        let refCast = ref as! QueryRefObservation<GetPublicAdventureOverviewQuery.Data,GetPublicAdventureOverviewQuery.Variables>
        return try await refCast.execute(fetchPolicy: fetchPolicy)
        
   }
}






public class GetPublicRouteDetailQuery{

  let dataConnect: DataConnect

  init(dataConnect: DataConnect) {
    self.dataConnect = dataConnect
  }

  public static let OperationName = "GetPublicRouteDetail"

  public typealias Ref = QueryRefObservation<GetPublicRouteDetailQuery.Data,GetPublicRouteDetailQuery.Variables>

  public struct Variables: OperationVariable {
  
        
        public var
routeId: UUID


    
    
    
    public init (
        
routeId: UUID

        
        ) {
        self.routeId = routeId
        

        
    }

    public static func == (lhs: Variables, rhs: Variables) -> Bool {
      
        return lhs.routeId == rhs.routeId
              
    }

    
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(routeId)
  
}

    enum CodingKeys: String, CodingKey {
      
      case routeId
      
    }

    public func encode(to encoder: Encoder) throws {
      var container = encoder.container(keyedBy: CodingKeys.self)
      let codecHelper = CodecHelper<CodingKeys>()
      
      
      try codecHelper.encode(routeId, forKey: .routeId, container: &container)
      
      
    }

  }

  public struct Data: Decodable, Sendable {




public struct Route: Decodable, Sendable ,Hashable, Equatable, Identifiable {
  


public var 
id: UUID



public var 
name: String



public var 
brief: String?



public var 
intro: String?



public var 
day: Int



public var 
sortOrder: Int



public var 
defaultTransportType: TransportType





public struct Adventure: Decodable, Sendable ,Hashable, Equatable, Identifiable {
  


public var 
id: UUID



public var 
name: String



public var 
visibility: AdventureVisibility


  
  public var adventureKey: AdventureKey {
    return AdventureKey(
      
      id: id
    )
  }

  
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(id)
  
}
public static func == (lhs: Adventure, rhs: Adventure) -> Bool {
    
    return lhs.id == rhs.id 
        
  }

  

  
  enum CodingKeys: String, CodingKey {
    
    case id
    
    case name
    
    case visibility
    
  }

  public init(from decoder: any Decoder) throws {
    var container = try decoder.container(keyedBy: CodingKeys.self)
    let codecHelper = CodecHelper<CodingKeys>()

    
    
    self.id = try codecHelper.decode(UUID.self, forKey: .id, container: &container)
    
    
    
    self.name = try codecHelper.decode(String.self, forKey: .name, container: &container)
    
    
    
    self.visibility = try codecHelper.decode(AdventureVisibility.self, forKey: .visibility, container: &container)
    
    
  }
}
public var 
adventure: Adventure





public struct RouteWaypointPublicWaypoints: Decodable, Sendable ,Hashable, Equatable, Identifiable {
  


public var 
id: UUID



public var 
routeId: UUID



public var 
applePlaceId: String



public var 
displayName: String?



public var 
icon: String



public var 
intro: String?



public var 
startTime: String?



public var 
endTime: String?



public var 
checkInRadius: Double



public var 
sortOrder: Int


  
  public var routeWaypointPublicWaypointsKey: RouteWaypointKey {
    return RouteWaypointKey(
      
      id: id
    )
  }

  
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(id)
  
}
public static func == (lhs: RouteWaypointPublicWaypoints, rhs: RouteWaypointPublicWaypoints) -> Bool {
    
    return lhs.id == rhs.id 
        
  }

  

  
  enum CodingKeys: String, CodingKey {
    
    case id
    
    case routeId
    
    case applePlaceId
    
    case displayName
    
    case icon
    
    case intro
    
    case startTime
    
    case endTime
    
    case checkInRadius
    
    case sortOrder
    
  }

  public init(from decoder: any Decoder) throws {
    var container = try decoder.container(keyedBy: CodingKeys.self)
    let codecHelper = CodecHelper<CodingKeys>()

    
    
    self.id = try codecHelper.decode(UUID.self, forKey: .id, container: &container)
    
    
    
    self.routeId = try codecHelper.decode(UUID.self, forKey: .routeId, container: &container)
    
    
    
    self.applePlaceId = try codecHelper.decode(String.self, forKey: .applePlaceId, container: &container)
    
    
    
    self.displayName = try codecHelper.decode(String?.self, forKey: .displayName, container: &container)
    
    
    
    self.icon = try codecHelper.decode(String.self, forKey: .icon, container: &container)
    
    
    
    self.intro = try codecHelper.decode(String?.self, forKey: .intro, container: &container)
    
    
    
    self.startTime = try codecHelper.decode(String?.self, forKey: .startTime, container: &container)
    
    
    
    self.endTime = try codecHelper.decode(String?.self, forKey: .endTime, container: &container)
    
    
    
    self.checkInRadius = try codecHelper.decode(Double.self, forKey: .checkInRadius, container: &container)
    
    
    
    self.sortOrder = try codecHelper.decode(Int.self, forKey: .sortOrder, container: &container)
    
    
  }
}
public var 
publicWaypoints: [RouteWaypointPublicWaypoints]





public struct PointLegPublicPointLegs: Decodable, Sendable ,Hashable, Equatable, Identifiable {
  


public var 
id: UUID



public var 
routeId: UUID



public var 
startingRouteWaypointId: UUID



public var 
endingRouteWaypointId: UUID



public var 
transportType: TransportType



public var 
sortOrder: Int



public var 
expectedTravelTime: Int?



public var 
distance: Int?


  
  public var pointLegPublicPointLegsKey: PointLegKey {
    return PointLegKey(
      
      id: id
    )
  }

  
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(id)
  
}
public static func == (lhs: PointLegPublicPointLegs, rhs: PointLegPublicPointLegs) -> Bool {
    
    return lhs.id == rhs.id 
        
  }

  

  
  enum CodingKeys: String, CodingKey {
    
    case id
    
    case routeId
    
    case startingRouteWaypointId
    
    case endingRouteWaypointId
    
    case transportType
    
    case sortOrder
    
    case expectedTravelTime
    
    case distance
    
  }

  public init(from decoder: any Decoder) throws {
    var container = try decoder.container(keyedBy: CodingKeys.self)
    let codecHelper = CodecHelper<CodingKeys>()

    
    
    self.id = try codecHelper.decode(UUID.self, forKey: .id, container: &container)
    
    
    
    self.routeId = try codecHelper.decode(UUID.self, forKey: .routeId, container: &container)
    
    
    
    self.startingRouteWaypointId = try codecHelper.decode(UUID.self, forKey: .startingRouteWaypointId, container: &container)
    
    
    
    self.endingRouteWaypointId = try codecHelper.decode(UUID.self, forKey: .endingRouteWaypointId, container: &container)
    
    
    
    self.transportType = try codecHelper.decode(TransportType.self, forKey: .transportType, container: &container)
    
    
    
    self.sortOrder = try codecHelper.decode(Int.self, forKey: .sortOrder, container: &container)
    
    
    
    self.expectedTravelTime = try codecHelper.decode(Int?.self, forKey: .expectedTravelTime, container: &container)
    
    
    
    self.distance = try codecHelper.decode(Int?.self, forKey: .distance, container: &container)
    
    
  }
}
public var 
publicPointLegs: [PointLegPublicPointLegs]


  
  public var routeKey: RouteKey {
    return RouteKey(
      
      id: id
    )
  }

  
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(id)
  
}
public static func == (lhs: Route, rhs: Route) -> Bool {
    
    return lhs.id == rhs.id 
        
  }

  

  
  enum CodingKeys: String, CodingKey {
    
    case id
    
    case name
    
    case brief
    
    case intro
    
    case day
    
    case sortOrder
    
    case defaultTransportType
    
    case adventure
    
    case publicWaypoints
    
    case publicPointLegs
    
  }

  public init(from decoder: any Decoder) throws {
    var container = try decoder.container(keyedBy: CodingKeys.self)
    let codecHelper = CodecHelper<CodingKeys>()

    
    
    self.id = try codecHelper.decode(UUID.self, forKey: .id, container: &container)
    
    
    
    self.name = try codecHelper.decode(String.self, forKey: .name, container: &container)
    
    
    
    self.brief = try codecHelper.decode(String?.self, forKey: .brief, container: &container)
    
    
    
    self.intro = try codecHelper.decode(String?.self, forKey: .intro, container: &container)
    
    
    
    self.day = try codecHelper.decode(Int.self, forKey: .day, container: &container)
    
    
    
    self.sortOrder = try codecHelper.decode(Int.self, forKey: .sortOrder, container: &container)
    
    
    
    self.defaultTransportType = try codecHelper.decode(TransportType.self, forKey: .defaultTransportType, container: &container)
    
    
    
    self.adventure = try codecHelper.decode(Adventure.self, forKey: .adventure, container: &container)
    
    
    self.publicWaypoints = try codecHelper.decode([RouteWaypointPublicWaypoints].self, forKey: .publicWaypoints, container: &container)
    
    
    self.publicPointLegs = try codecHelper.decode([PointLegPublicPointLegs].self, forKey: .publicPointLegs, container: &container)
    
    
  }
}
public var 
route: Route?



public var 
waypointClueStats: [AnyValue]?

  }

  public func ref(
        
routeId: UUID

        ) -> QueryRefObservation<GetPublicRouteDetailQuery.Data,GetPublicRouteDetailQuery.Variables>  {
        var variables = GetPublicRouteDetailQuery.Variables(routeId:routeId)
        

        let ref = dataConnect.query(name: "GetPublicRouteDetail", variables: variables, resultsDataType:GetPublicRouteDetailQuery.Data.self, publisher: .observableMacro)
        return ref as! QueryRefObservation<GetPublicRouteDetailQuery.Data,GetPublicRouteDetailQuery.Variables>
   }

  @MainActor
   public func execute( fetchPolicy: QueryFetchPolicy = .preferCache,  
        
routeId: UUID

        ) async throws -> OperationResult<GetPublicRouteDetailQuery.Data> {
        var variables = GetPublicRouteDetailQuery.Variables(routeId:routeId)
        

        let ref = dataConnect.query(name: "GetPublicRouteDetail", variables: variables, resultsDataType:GetPublicRouteDetailQuery.Data.self, publisher: .observableMacro)
        
        let refCast = ref as! QueryRefObservation<GetPublicRouteDetailQuery.Data,GetPublicRouteDetailQuery.Variables>
        return try await refCast.execute(fetchPolicy: fetchPolicy)
        
   }
}






public class GetPublicWaypointDetailQuery{

  let dataConnect: DataConnect

  init(dataConnect: DataConnect) {
    self.dataConnect = dataConnect
  }

  public static let OperationName = "GetPublicWaypointDetail"

  public typealias Ref = QueryRefObservation<GetPublicWaypointDetailQuery.Data,GetPublicWaypointDetailQuery.Variables>

  public struct Variables: OperationVariable {
  
        
        public var
waypointId: UUID


    
    
    
    public init (
        
waypointId: UUID

        
        ) {
        self.waypointId = waypointId
        

        
    }

    public static func == (lhs: Variables, rhs: Variables) -> Bool {
      
        return lhs.waypointId == rhs.waypointId
              
    }

    
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(waypointId)
  
}

    enum CodingKeys: String, CodingKey {
      
      case waypointId
      
    }

    public func encode(to encoder: Encoder) throws {
      var container = encoder.container(keyedBy: CodingKeys.self)
      let codecHelper = CodecHelper<CodingKeys>()
      
      
      try codecHelper.encode(waypointId, forKey: .waypointId, container: &container)
      
      
    }

  }

  public struct Data: Decodable, Sendable {




public struct RouteWaypointWaypoint: Decodable, Sendable ,Hashable, Equatable, Identifiable {
  


public var 
id: UUID



public var 
routeId: UUID



public var 
applePlaceId: String



public var 
displayName: String?



public var 
icon: String



public var 
intro: String?



public var 
startTime: String?



public var 
endTime: String?



public var 
checkInRadius: Double



public var 
sortOrder: Int





public struct Route: Decodable, Sendable ,Hashable, Equatable, Identifiable {
  


public var 
id: UUID



public var 
name: String



public var 
day: Int





public struct Adventure: Decodable, Sendable ,Hashable, Equatable, Identifiable {
  


public var 
id: UUID



public var 
name: String



public var 
visibility: AdventureVisibility


  
  public var adventureKey: AdventureKey {
    return AdventureKey(
      
      id: id
    )
  }

  
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(id)
  
}
public static func == (lhs: Adventure, rhs: Adventure) -> Bool {
    
    return lhs.id == rhs.id 
        
  }

  

  
  enum CodingKeys: String, CodingKey {
    
    case id
    
    case name
    
    case visibility
    
  }

  public init(from decoder: any Decoder) throws {
    var container = try decoder.container(keyedBy: CodingKeys.self)
    let codecHelper = CodecHelper<CodingKeys>()

    
    
    self.id = try codecHelper.decode(UUID.self, forKey: .id, container: &container)
    
    
    
    self.name = try codecHelper.decode(String.self, forKey: .name, container: &container)
    
    
    
    self.visibility = try codecHelper.decode(AdventureVisibility.self, forKey: .visibility, container: &container)
    
    
  }
}
public var 
adventure: Adventure


  
  public var routeKey: RouteKey {
    return RouteKey(
      
      id: id
    )
  }

  
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(id)
  
}
public static func == (lhs: Route, rhs: Route) -> Bool {
    
    return lhs.id == rhs.id 
        
  }

  

  
  enum CodingKeys: String, CodingKey {
    
    case id
    
    case name
    
    case day
    
    case adventure
    
  }

  public init(from decoder: any Decoder) throws {
    var container = try decoder.container(keyedBy: CodingKeys.self)
    let codecHelper = CodecHelper<CodingKeys>()

    
    
    self.id = try codecHelper.decode(UUID.self, forKey: .id, container: &container)
    
    
    
    self.name = try codecHelper.decode(String.self, forKey: .name, container: &container)
    
    
    
    self.day = try codecHelper.decode(Int.self, forKey: .day, container: &container)
    
    
    
    self.adventure = try codecHelper.decode(Adventure.self, forKey: .adventure, container: &container)
    
    
  }
}
public var 
route: Route





public struct CluePublicClues: Decodable, Sendable ,Hashable, Equatable, Identifiable {
  


public var 
id: UUID



public var 
name: String



public var 
brief: String?



public var 
icon: String



public var 
sortOrder: Int


  
  public var cluePublicCluesKey: ClueKey {
    return ClueKey(
      
      id: id
    )
  }

  
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(id)
  
}
public static func == (lhs: CluePublicClues, rhs: CluePublicClues) -> Bool {
    
    return lhs.id == rhs.id 
        
  }

  

  
  enum CodingKeys: String, CodingKey {
    
    case id
    
    case name
    
    case brief
    
    case icon
    
    case sortOrder
    
  }

  public init(from decoder: any Decoder) throws {
    var container = try decoder.container(keyedBy: CodingKeys.self)
    let codecHelper = CodecHelper<CodingKeys>()

    
    
    self.id = try codecHelper.decode(UUID.self, forKey: .id, container: &container)
    
    
    
    self.name = try codecHelper.decode(String.self, forKey: .name, container: &container)
    
    
    
    self.brief = try codecHelper.decode(String?.self, forKey: .brief, container: &container)
    
    
    
    self.icon = try codecHelper.decode(String.self, forKey: .icon, container: &container)
    
    
    
    self.sortOrder = try codecHelper.decode(Int.self, forKey: .sortOrder, container: &container)
    
    
  }
}
public var 
publicClues: [CluePublicClues]


  
  public var routeWaypointWaypointKey: RouteWaypointKey {
    return RouteWaypointKey(
      
      id: id
    )
  }

  
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(id)
  
}
public static func == (lhs: RouteWaypointWaypoint, rhs: RouteWaypointWaypoint) -> Bool {
    
    return lhs.id == rhs.id 
        
  }

  

  
  enum CodingKeys: String, CodingKey {
    
    case id
    
    case routeId
    
    case applePlaceId
    
    case displayName
    
    case icon
    
    case intro
    
    case startTime
    
    case endTime
    
    case checkInRadius
    
    case sortOrder
    
    case route
    
    case publicClues
    
  }

  public init(from decoder: any Decoder) throws {
    var container = try decoder.container(keyedBy: CodingKeys.self)
    let codecHelper = CodecHelper<CodingKeys>()

    
    
    self.id = try codecHelper.decode(UUID.self, forKey: .id, container: &container)
    
    
    
    self.routeId = try codecHelper.decode(UUID.self, forKey: .routeId, container: &container)
    
    
    
    self.applePlaceId = try codecHelper.decode(String.self, forKey: .applePlaceId, container: &container)
    
    
    
    self.displayName = try codecHelper.decode(String?.self, forKey: .displayName, container: &container)
    
    
    
    self.icon = try codecHelper.decode(String.self, forKey: .icon, container: &container)
    
    
    
    self.intro = try codecHelper.decode(String?.self, forKey: .intro, container: &container)
    
    
    
    self.startTime = try codecHelper.decode(String?.self, forKey: .startTime, container: &container)
    
    
    
    self.endTime = try codecHelper.decode(String?.self, forKey: .endTime, container: &container)
    
    
    
    self.checkInRadius = try codecHelper.decode(Double.self, forKey: .checkInRadius, container: &container)
    
    
    
    self.sortOrder = try codecHelper.decode(Int.self, forKey: .sortOrder, container: &container)
    
    
    
    self.route = try codecHelper.decode(Route.self, forKey: .route, container: &container)
    
    
    self.publicClues = try codecHelper.decode([CluePublicClues].self, forKey: .publicClues, container: &container)
    
    
  }
}
public var 
waypoint: RouteWaypointWaypoint?



public var 
neighbors: AnyValue?

  }

  public func ref(
        
waypointId: UUID

        ) -> QueryRefObservation<GetPublicWaypointDetailQuery.Data,GetPublicWaypointDetailQuery.Variables>  {
        var variables = GetPublicWaypointDetailQuery.Variables(waypointId:waypointId)
        

        let ref = dataConnect.query(name: "GetPublicWaypointDetail", variables: variables, resultsDataType:GetPublicWaypointDetailQuery.Data.self, publisher: .observableMacro)
        return ref as! QueryRefObservation<GetPublicWaypointDetailQuery.Data,GetPublicWaypointDetailQuery.Variables>
   }

  @MainActor
   public func execute( fetchPolicy: QueryFetchPolicy = .preferCache,  
        
waypointId: UUID

        ) async throws -> OperationResult<GetPublicWaypointDetailQuery.Data> {
        var variables = GetPublicWaypointDetailQuery.Variables(waypointId:waypointId)
        

        let ref = dataConnect.query(name: "GetPublicWaypointDetail", variables: variables, resultsDataType:GetPublicWaypointDetailQuery.Data.self, publisher: .observableMacro)
        
        let refCast = ref as! QueryRefObservation<GetPublicWaypointDetailQuery.Data,GetPublicWaypointDetailQuery.Variables>
        return try await refCast.execute(fetchPolicy: fetchPolicy)
        
   }
}






public class GetPublicClueDetailQuery{

  let dataConnect: DataConnect

  init(dataConnect: DataConnect) {
    self.dataConnect = dataConnect
  }

  public static let OperationName = "GetPublicClueDetail"

  public typealias Ref = QueryRefObservation<GetPublicClueDetailQuery.Data,GetPublicClueDetailQuery.Variables>

  public struct Variables: OperationVariable {
  
        
        public var
clueId: UUID


    
    
    
    public init (
        
clueId: UUID

        
        ) {
        self.clueId = clueId
        

        
    }

    public static func == (lhs: Variables, rhs: Variables) -> Bool {
      
        return lhs.clueId == rhs.clueId
              
    }

    
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(clueId)
  
}

    enum CodingKeys: String, CodingKey {
      
      case clueId
      
    }

    public func encode(to encoder: Encoder) throws {
      var container = encoder.container(keyedBy: CodingKeys.self)
      let codecHelper = CodecHelper<CodingKeys>()
      
      
      try codecHelper.encode(clueId, forKey: .clueId, container: &container)
      
      
    }

  }

  public struct Data: Decodable, Sendable {




public struct Clue: Decodable, Sendable ,Hashable, Equatable, Identifiable {
  


public var 
id: UUID



public var 
name: String



public var 
brief: String?



public var 
detail: String



public var 
icon: String



public var 
sortOrder: Int





public struct RouteWaypoint: Decodable, Sendable ,Hashable, Equatable, Identifiable {
  


public var 
id: UUID



public var 
displayName: String?



public var 
applePlaceId: String





public struct Route: Decodable, Sendable ,Hashable, Equatable, Identifiable {
  


public var 
id: UUID



public var 
name: String



public var 
day: Int





public struct Adventure: Decodable, Sendable ,Hashable, Equatable, Identifiable {
  


public var 
id: UUID



public var 
name: String



public var 
visibility: AdventureVisibility


  
  public var adventureKey: AdventureKey {
    return AdventureKey(
      
      id: id
    )
  }

  
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(id)
  
}
public static func == (lhs: Adventure, rhs: Adventure) -> Bool {
    
    return lhs.id == rhs.id 
        
  }

  

  
  enum CodingKeys: String, CodingKey {
    
    case id
    
    case name
    
    case visibility
    
  }

  public init(from decoder: any Decoder) throws {
    var container = try decoder.container(keyedBy: CodingKeys.self)
    let codecHelper = CodecHelper<CodingKeys>()

    
    
    self.id = try codecHelper.decode(UUID.self, forKey: .id, container: &container)
    
    
    
    self.name = try codecHelper.decode(String.self, forKey: .name, container: &container)
    
    
    
    self.visibility = try codecHelper.decode(AdventureVisibility.self, forKey: .visibility, container: &container)
    
    
  }
}
public var 
adventure: Adventure


  
  public var routeKey: RouteKey {
    return RouteKey(
      
      id: id
    )
  }

  
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(id)
  
}
public static func == (lhs: Route, rhs: Route) -> Bool {
    
    return lhs.id == rhs.id 
        
  }

  

  
  enum CodingKeys: String, CodingKey {
    
    case id
    
    case name
    
    case day
    
    case adventure
    
  }

  public init(from decoder: any Decoder) throws {
    var container = try decoder.container(keyedBy: CodingKeys.self)
    let codecHelper = CodecHelper<CodingKeys>()

    
    
    self.id = try codecHelper.decode(UUID.self, forKey: .id, container: &container)
    
    
    
    self.name = try codecHelper.decode(String.self, forKey: .name, container: &container)
    
    
    
    self.day = try codecHelper.decode(Int.self, forKey: .day, container: &container)
    
    
    
    self.adventure = try codecHelper.decode(Adventure.self, forKey: .adventure, container: &container)
    
    
  }
}
public var 
route: Route


  
  public var routeWaypointKey: RouteWaypointKey {
    return RouteWaypointKey(
      
      id: id
    )
  }

  
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(id)
  
}
public static func == (lhs: RouteWaypoint, rhs: RouteWaypoint) -> Bool {
    
    return lhs.id == rhs.id 
        
  }

  

  
  enum CodingKeys: String, CodingKey {
    
    case id
    
    case displayName
    
    case applePlaceId
    
    case route
    
  }

  public init(from decoder: any Decoder) throws {
    var container = try decoder.container(keyedBy: CodingKeys.self)
    let codecHelper = CodecHelper<CodingKeys>()

    
    
    self.id = try codecHelper.decode(UUID.self, forKey: .id, container: &container)
    
    
    
    self.displayName = try codecHelper.decode(String?.self, forKey: .displayName, container: &container)
    
    
    
    self.applePlaceId = try codecHelper.decode(String.self, forKey: .applePlaceId, container: &container)
    
    
    
    self.route = try codecHelper.decode(Route.self, forKey: .route, container: &container)
    
    
  }
}
public var 
routeWaypoint: RouteWaypoint





public struct ClueLocationConditionLocationCondition: Decodable, Sendable ,Hashable, Equatable, Identifiable {
  


public var 
id: UUID



public var 
clueId: UUID



public var 
latitude: Double



public var 
longitude: Double



public var 
radius: Double



public var 
guide: String


  
  public var clueLocationConditionLocationConditionKey: ClueLocationConditionKey {
    return ClueLocationConditionKey(
      
      id: id
    )
  }

  
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(id)
  
}
public static func == (lhs: ClueLocationConditionLocationCondition, rhs: ClueLocationConditionLocationCondition) -> Bool {
    
    return lhs.id == rhs.id 
        
  }

  

  
  enum CodingKeys: String, CodingKey {
    
    case id
    
    case clueId
    
    case latitude
    
    case longitude
    
    case radius
    
    case guide
    
  }

  public init(from decoder: any Decoder) throws {
    var container = try decoder.container(keyedBy: CodingKeys.self)
    let codecHelper = CodecHelper<CodingKeys>()

    
    
    self.id = try codecHelper.decode(UUID.self, forKey: .id, container: &container)
    
    
    
    self.clueId = try codecHelper.decode(UUID.self, forKey: .clueId, container: &container)
    
    
    
    self.latitude = try codecHelper.decode(Double.self, forKey: .latitude, container: &container)
    
    
    
    self.longitude = try codecHelper.decode(Double.self, forKey: .longitude, container: &container)
    
    
    
    self.radius = try codecHelper.decode(Double.self, forKey: .radius, container: &container)
    
    
    
    self.guide = try codecHelper.decode(String.self, forKey: .guide, container: &container)
    
    
  }
}
public var 
locationCondition: ClueLocationConditionLocationCondition?





public struct CluePhotoConditionPhotoCondition: Decodable, Sendable ,Hashable, Equatable, Identifiable {
  


public var 
id: UUID



public var 
clueId: UUID



public var 
name: String



public var 
referenceImagePath: String



public var 
threshold: Double


  
  public var cluePhotoConditionPhotoConditionKey: CluePhotoConditionKey {
    return CluePhotoConditionKey(
      
      id: id
    )
  }

  
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(id)
  
}
public static func == (lhs: CluePhotoConditionPhotoCondition, rhs: CluePhotoConditionPhotoCondition) -> Bool {
    
    return lhs.id == rhs.id 
        
  }

  

  
  enum CodingKeys: String, CodingKey {
    
    case id
    
    case clueId
    
    case name
    
    case referenceImagePath
    
    case threshold
    
  }

  public init(from decoder: any Decoder) throws {
    var container = try decoder.container(keyedBy: CodingKeys.self)
    let codecHelper = CodecHelper<CodingKeys>()

    
    
    self.id = try codecHelper.decode(UUID.self, forKey: .id, container: &container)
    
    
    
    self.clueId = try codecHelper.decode(UUID.self, forKey: .clueId, container: &container)
    
    
    
    self.name = try codecHelper.decode(String.self, forKey: .name, container: &container)
    
    
    
    self.referenceImagePath = try codecHelper.decode(String.self, forKey: .referenceImagePath, container: &container)
    
    
    
    self.threshold = try codecHelper.decode(Double.self, forKey: .threshold, container: &container)
    
    
  }
}
public var 
photoCondition: CluePhotoConditionPhotoCondition?





public struct ClueQuestionConditionQuestionCondition: Decodable, Sendable ,Hashable, Equatable, Identifiable {
  


public var 
id: UUID



public var 
clueId: UUID



public var 
question: String



public var 
hint: String


  
  public var clueQuestionConditionQuestionConditionKey: ClueQuestionConditionKey {
    return ClueQuestionConditionKey(
      
      id: id
    )
  }

  
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(id)
  
}
public static func == (lhs: ClueQuestionConditionQuestionCondition, rhs: ClueQuestionConditionQuestionCondition) -> Bool {
    
    return lhs.id == rhs.id 
        
  }

  

  
  enum CodingKeys: String, CodingKey {
    
    case id
    
    case clueId
    
    case question
    
    case hint
    
  }

  public init(from decoder: any Decoder) throws {
    var container = try decoder.container(keyedBy: CodingKeys.self)
    let codecHelper = CodecHelper<CodingKeys>()

    
    
    self.id = try codecHelper.decode(UUID.self, forKey: .id, container: &container)
    
    
    
    self.clueId = try codecHelper.decode(UUID.self, forKey: .clueId, container: &container)
    
    
    
    self.question = try codecHelper.decode(String.self, forKey: .question, container: &container)
    
    
    
    self.hint = try codecHelper.decode(String.self, forKey: .hint, container: &container)
    
    
  }
}
public var 
questionCondition: ClueQuestionConditionQuestionCondition?


  
  public var clueKey: ClueKey {
    return ClueKey(
      
      id: id
    )
  }

  
public func hash(into hasher: inout Hasher) {
  
  hasher.combine(id)
  
}
public static func == (lhs: Clue, rhs: Clue) -> Bool {
    
    return lhs.id == rhs.id 
        
  }

  

  
  enum CodingKeys: String, CodingKey {
    
    case id
    
    case name
    
    case brief
    
    case detail
    
    case icon
    
    case sortOrder
    
    case routeWaypoint
    
    case locationCondition
    
    case photoCondition
    
    case questionCondition
    
  }

  public init(from decoder: any Decoder) throws {
    var container = try decoder.container(keyedBy: CodingKeys.self)
    let codecHelper = CodecHelper<CodingKeys>()

    
    
    self.id = try codecHelper.decode(UUID.self, forKey: .id, container: &container)
    
    
    
    self.name = try codecHelper.decode(String.self, forKey: .name, container: &container)
    
    
    
    self.brief = try codecHelper.decode(String?.self, forKey: .brief, container: &container)
    
    
    
    self.detail = try codecHelper.decode(String.self, forKey: .detail, container: &container)
    
    
    
    self.icon = try codecHelper.decode(String.self, forKey: .icon, container: &container)
    
    
    
    self.sortOrder = try codecHelper.decode(Int.self, forKey: .sortOrder, container: &container)
    
    
    
    self.routeWaypoint = try codecHelper.decode(RouteWaypoint.self, forKey: .routeWaypoint, container: &container)
    
    
    
    self.locationCondition = try codecHelper.decode(ClueLocationConditionLocationCondition?.self, forKey: .locationCondition, container: &container)
    
    
    
    self.photoCondition = try codecHelper.decode(CluePhotoConditionPhotoCondition?.self, forKey: .photoCondition, container: &container)
    
    
    
    self.questionCondition = try codecHelper.decode(ClueQuestionConditionQuestionCondition?.self, forKey: .questionCondition, container: &container)
    
    
  }
}
public var 
clue: Clue?

  }

  public func ref(
        
clueId: UUID

        ) -> QueryRefObservation<GetPublicClueDetailQuery.Data,GetPublicClueDetailQuery.Variables>  {
        var variables = GetPublicClueDetailQuery.Variables(clueId:clueId)
        

        let ref = dataConnect.query(name: "GetPublicClueDetail", variables: variables, resultsDataType:GetPublicClueDetailQuery.Data.self, publisher: .observableMacro)
        return ref as! QueryRefObservation<GetPublicClueDetailQuery.Data,GetPublicClueDetailQuery.Variables>
   }

  @MainActor
   public func execute( fetchPolicy: QueryFetchPolicy = .preferCache,  
        
clueId: UUID

        ) async throws -> OperationResult<GetPublicClueDetailQuery.Data> {
        var variables = GetPublicClueDetailQuery.Variables(clueId:clueId)
        

        let ref = dataConnect.query(name: "GetPublicClueDetail", variables: variables, resultsDataType:GetPublicClueDetailQuery.Data.self, publisher: .observableMacro)
        
        let refCast = ref as! QueryRefObservation<GetPublicClueDetailQuery.Data,GetPublicClueDetailQuery.Variables>
        return try await refCast.execute(fetchPolicy: fetchPolicy)
        
   }
}


