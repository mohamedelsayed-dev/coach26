#pragma once
#include "CoreMinimal.h"
#include "GameFramework/Actor.h"
#include "Components/StaticMeshComponent.h"
#include "Components/SphereComponent.h"
#include "RLBall.generated.h"

UCLASS()
class ARLBall : public AActor
{
	GENERATED_BODY()
public:
	ARLBall();
	virtual void BeginPlay() override;
	UPROPERTY(VisibleAnywhere, BlueprintReadOnly) UStaticMeshComponent* Mesh;
	UPROPERTY(VisibleAnywhere, BlueprintReadOnly) USphereComponent* Ball;
	UPROPERTY() TArray<UStaticMeshComponent*> Patches;
	void Kick(const FVector& Impulse);
	void ResetAt(const FVector& Loc);
};
