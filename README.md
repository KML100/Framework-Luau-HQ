It is a framework, an innovative one at that, however undocumented as of now. The framework is still in a highly volatile state since, I am in the midst of building a game on top of it to refiene the API and usage patterns to allow for a more fluid development flow in the future.

Currently the framework contains many capabilities the Roblox engine does not give you straight out of the Box. Major ones being these listed below.

ObjectService: 
Object Oriented Object Factory allowing for proper encapsulated OOP in Luau with a minimal Domain-Specific Language.

ECS: 
One of the only parallel ECS implementations in the Roblox development space. It uses the actor interface Roblox exposes to developers to acchive multicore execution.

ReplicatonService: 
A replication framework that allows for automatic Luau table replication from server to the client with delta syncing.

DataService:
A full profile store implementation with session locking and automatic user data saving.

And 12 other services / primitives.
