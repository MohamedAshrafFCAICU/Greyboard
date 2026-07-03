using System.Reflection;
using NetArchTest.Rules;
using Xunit;
using FluentAssertions;

namespace FCAI.Greyboard.Architecture.Tests
{
    public class ArchitectureTests
    {
        private const string DomainNamespace = "FCAI.Greyboard.Domain";
        private const string ApplicationNamespace = "FCAI.Greyboard.Application";
        private const string InfrastructureNamespace = "FCAI.Greyboard.Infrastructure";
        private const string PersistenceNamespace = "FCAI.Greyboard.Infrastructure.Persistence";
        private const string ApiNamespace = "FCAI.Greyboard.API";

        [Fact]
        public void DomainLayer_ShouldNotHaveDependenciesOn_OtherLayers()
        {
            var domainAssembly = Assembly.Load(DomainNamespace);

            var otherLayers = new[]
            {
                ApplicationNamespace,
                InfrastructureNamespace,
                PersistenceNamespace,
                ApiNamespace
            };

            var result = Types
                .InAssembly(domainAssembly)
                .ShouldNot()
                .HaveDependencyOnAny(otherLayers)
                .GetResult();

            result.IsSuccessful.Should().BeTrue();
        }

        [Fact]
        public void ApplicationLayer_ShouldNotHaveDependenciesOn_InfrastructureOrApi()
        {
            var applicationAssembly = Assembly.Load(ApplicationNamespace);

            var infrastructureAndApi = new[]
            {
                InfrastructureNamespace,
                PersistenceNamespace,
                ApiNamespace
            };

            var result = Types
                .InAssembly(applicationAssembly)
                .ShouldNot()
                .HaveDependencyOnAny(infrastructureAndApi)
                .GetResult();

            result.IsSuccessful.Should().BeTrue();
        }

        [Fact]
        public void InfrastructureLayer_ShouldNotHaveDependenciesOn_Api()
        {
            var infrastructureAssembly = Assembly.Load(InfrastructureNamespace);

            var result = Types
                .InAssembly(infrastructureAssembly)
                .ShouldNot()
                .HaveDependencyOn(ApiNamespace)
                .GetResult();

            result.IsSuccessful.Should().BeTrue();
        }
    }
}
