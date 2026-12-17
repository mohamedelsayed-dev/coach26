#pragma once
#include "CoreMinimal.h"
#include "GameFramework/Actor.h"
#include "Components/StaticMeshComponent.h"
#include "RLBall.generated.h"

UCLASS()
class ARLBall : public AActor
{
	GENERATED_BODY()
public:
	ARLBall();
	virtual void BeginPlay() override;
	UPROPERTY(VisibleAnywhere, BlueprintReadOnly) UStaticMeshComponent* Mesh;
	void Kick(const FVector& Impulse);
	void ResetAt(const FVector& Loc);
};
