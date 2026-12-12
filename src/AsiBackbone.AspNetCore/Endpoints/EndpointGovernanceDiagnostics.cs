using Microsoft.AspNetCore.Http;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Logging;

namespace AsiBackbone.AspNetCore.Endpoints;

internal static class EndpointGovernanceDiagnostics
{
    private static readonly Action<ILogger, string, Exception?> MissingMetadataOverride = LoggerMessage.Define<string>(
        LogLevel.Warning,
        new EventId(4200, "MissingGovernanceMetadataAllowed"),
        "Endpoint {OperationName} has no AsiBackbone governance metadata and is passing through because RequireGovernanceMetadata is disabled. This compatibility opt-out does not provide governance coverage.");

    private static readonly Action<ILogger, string, Exception?> MissingPolicyEvaluatorOverride = LoggerMessage.Define<string>(
        LogLevel.Warning,
        new EventId(4201, "MissingPolicyEvaluatorAllowed"),
        "Endpoint {OperationName} requested policy evaluation without a registered evaluator. The policy stage is being skipped because FailClosedWhenPolicyEvaluatorMissing is disabled; later capability and audit stages still apply.");

    private static readonly Action<ILogger, string, Exception?> MissingCapabilityValidatorOverride = LoggerMessage.Define<string>(
        LogLevel.Warning,
        new EventId(4202, "MissingCapabilityValidatorAllowed"),
        "Endpoint {OperationName} requested capability validation without a registered validator. The capability stage is being skipped because FailClosedWhenCapabilityValidatorMissing is disabled; the current decision and later audit stage still apply.");

    private static readonly Action<ILogger, string, Exception?> MissingAuditSinkOverride = LoggerMessage.Define<string>(
        LogLevel.Warning,
        new EventId(4203, "MissingAuditSinkAllowed"),
        "Endpoint {OperationName} requested audit emission without a registered sink. Audit emission is being skipped because FailClosedWhenAuditSinkMissing is disabled; the current decision still controls execution. This warning is not a durable audit receipt.");

    private static readonly Action<ILogger, string, Exception?> TrustedCorrelationHeader = LoggerMessage.Define<string>(
        LogLevel.Warning,
        new EventId(4204, "InboundCorrelationHeaderTrusted"),
        "An inbound {HeaderName} value was accepted because TrustInboundCorrelationIdHeaders is enabled. The host must ensure a trusted ingress strips caller values and supplies its own; correlation identifiers are not identity or authorization evidence.");

    public static void LogMissingMetadataOverride(HttpContext context, string operationName)
    {
        Log(context, logger => MissingMetadataOverride(logger, operationName, null));
    }

    public static void LogMissingPolicyEvaluatorOverride(HttpContext context, string operationName)
    {
        Log(context, logger => MissingPolicyEvaluatorOverride(logger, operationName, null));
    }

    public static void LogMissingCapabilityValidatorOverride(HttpContext context, string operationName)
    {
        Log(context, logger => MissingCapabilityValidatorOverride(logger, operationName, null));
    }

    public static void LogMissingAuditSinkOverride(HttpContext context, string operationName)
    {
        Log(context, logger => MissingAuditSinkOverride(logger, operationName, null));
    }

    public static void LogTrustedCorrelationHeader(HttpContext context, string headerName)
    {
        Log(context, logger => TrustedCorrelationHeader(logger, headerName, null));
    }

    private static void Log(HttpContext context, Action<ILogger> write)
    {
        IServiceProvider? requestServices = context.RequestServices;
        ILogger<EndpointGovernanceMiddleware>? logger = requestServices?
            .GetService<ILogger<EndpointGovernanceMiddleware>>();
        if (logger is not null)
        {
            write(logger);
        }
    }
}
