using System.Reflection;
using NetArchTest.Rules;
using Xunit;
using FluentAssertions;
using System.Runtime.CompilerServices;

namespace FCAI.Greyboard.Architecture.Tests
{
    public class NamingConventionTests
    {
        private static Assembly[] GetAssemblies()
        {
            return new[]
            {
                Assembly.Load("FCAI.Greyboard.Domain"),
                Assembly.Load("FCAI.Greyboard.Application"),
                Assembly.Load("FCAI.Greyboard.Application.Abstraction"),
                Assembly.Load("FCAI.Greyboard.Infrastructure"),
                Assembly.Load("FCAI.Greyboard.Infrastructure.Persistence"),
                Assembly.Load("FCAI.Greyboard.API")
            };
        }

        [Fact]
        public void Interfaces_ShouldStartWith_I_AndBePascalCase()
        {
            var assemblies = GetAssemblies();
            var failingTypes = new List<string>();

            foreach (var assembly in assemblies)
            {
                var types = assembly.GetTypes()
                    .Where(t => t.IsInterface && IsNotCompilerGenerated(t));

                foreach (var type in types)
                {
                    var name = GetCleanTypeName(type);
                    if (name.Length < 2 || name[0] != 'I' || !char.IsUpper(name[1]))
                    {
                        failingTypes.Add(type.FullName ?? name);
                    }
                }
            }

            failingTypes.Should().BeEmpty("because all interfaces should start with 'I' and be PascalCase");
        }

        [Fact]
        public void Classes_ShouldBePascalCase()
        {
            var assemblies = GetAssemblies();
            var failingTypes = new List<string>();

            foreach (var assembly in assemblies)
            {
                var types = assembly.GetTypes()
                    .Where(t => t.IsClass && IsNotCompilerGenerated(t));

                foreach (var type in types)
                {
                    var name = GetCleanTypeName(type);
                    if (string.IsNullOrEmpty(name) || !char.IsUpper(name[0]))
                    {
                        failingTypes.Add(type.FullName ?? name);
                    }
                }
            }

            failingTypes.Should().BeEmpty("because all classes should be PascalCase");
        }

        [Fact]
        public void Methods_ShouldBePascalCase()
        {
            var assemblies = GetAssemblies();
            var failingMethods = new List<string>();

            foreach (var assembly in assemblies)
            {
                var types = assembly.GetTypes()
                    .Where(t => IsNotCompilerGenerated(t));

                foreach (var type in types)
                {
                    var methods = type.GetMethods(BindingFlags.Public | BindingFlags.NonPublic | BindingFlags.Instance | BindingFlags.Static | BindingFlags.DeclaredOnly)
                        .Where(m => !m.IsSpecialName && !IsCompilerGenerated(m)); 

                    foreach (var method in methods)
                    {
                        if (method.Name.StartsWith("<")) continue;

                        if (string.IsNullOrEmpty(method.Name) || !char.IsUpper(method.Name[0]))
                        {
                            failingMethods.Add($"{type.FullName}.{method.Name}");
                        }
                    }
                }
            }

            failingMethods.Should().BeEmpty("because all methods should be PascalCase");
        }

        private static bool IsNotCompilerGenerated(Type type)
        {
            return !type.Name.StartsWith("<") && !type.GetCustomAttributes(typeof(CompilerGeneratedAttribute), true).Any();
        }

        private static bool IsCompilerGenerated(MethodInfo method)
        {
            return method.GetCustomAttributes(typeof(CompilerGeneratedAttribute), true).Any();
        }

        private static string GetCleanTypeName(Type type)
        {
            var name = type.Name;
            var backtickIndex = name.IndexOf('`');
            if (backtickIndex > 0)
            {
                name = name.Substring(0, backtickIndex);
            }
            return name;
        }
    }
}
